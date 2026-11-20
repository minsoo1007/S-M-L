package wadiz.order.payment;

import java.sql.*;
import java.util.*;

import wadiz.common.DBManager;

/** 주문·모금액은 같은 트랜잭션, 외부 결제 통신은 트랜잭션 밖에서 실행. */
public class FundingService {
    private static final String NOW = "DATE_ADD(UTC_TIMESTAMP(), INTERVAL 9 HOUR)";
    private Connection open() throws Exception { return DBManager.getConnection(); }

    private void lockOpen(Connection c, int id) throws Exception {
        String sql = "SELECT p.funding_state, p.funding_end_at > " + NOW + " AS active, "
                + "COALESCE(m.status,'APPROVED') AS review_status FROM wadiz_product p "
                + "LEFT JOIN wadiz_project_meta m ON m.product_id=p.id WHERE p.id=? FOR UPDATE";
        try (PreparedStatement p = c.prepareStatement(sql)) {
            p.setInt(1, id);
            try (ResultSet r = p.executeQuery()) {
                if (!r.next() || !r.getBoolean("active")
                        || !"OPEN".equals(r.getString("funding_state"))
                        || !"APPROVED".equals(r.getString("review_status")))
                    throw new IllegalStateException("모집 중인 승인 프로젝트가 아닙니다: " + id);
            }
        }
    }
    public void checkOpen(int id) throws Exception {
        try (Connection c = open()) {
            c.setAutoCommit(false);
            try { lockOpen(c, id); c.commit(); }
            catch (Exception e) { c.rollback(); throw e; }
        }
    }
    private void totals(Connection c, int id) throws Exception {
        String sql = "UPDATE wadiz_product p SET total_amount="
                + "(SELECT COALESCE(SUM(amount),0) FROM wadiz_orders WHERE product_id=? "
                + "AND payment_status IN ('PENDING','SUCCESS','PROCESSING','UNKNOWN')), "
                + "supporters=(SELECT COUNT(*) FROM wadiz_orders WHERE product_id=? "
                + "AND payment_status IN ('PENDING','SUCCESS','PROCESSING','UNKNOWN')) WHERE p.id=?";
        try (PreparedStatement p = c.prepareStatement(sql)) {
            p.setInt(1,id); p.setInt(2,id); p.setInt(3,id); p.executeUpdate();
        }
        try (PreparedStatement p = c.prepareStatement("UPDATE wadiz_product p "
                + "LEFT JOIN wadiz_project_meta m ON m.product_id=p.id SET p.achievement_rate="
                + "LEAST(2147483647,FLOOR(p.total_amount * 100.0 / GREATEST(1,COALESCE(m.target_amount,1000000)))) "
                + "WHERE p.id=?")) {
            p.setInt(1,id); p.executeUpdate();
        }
    }
    public List<Integer> save(FundingDraft d, String name, String phone, String address) throws Exception {
        if (d.items.isEmpty()) throw new IllegalArgumentException("신청할 리워드가 없습니다.");
        try (Connection c = open()) {
            c.setAutoCommit(false);
            try {
                SortedSet<Integer> ids = new TreeSet<>();
                for (FundingDraft.Item i : d.items) ids.add(i.productId);
                // 동일한 프로젝트를 같은 순서로 잠가 장바구니 요청의 교착 가능성을 줄임.
                for (int id : ids) lockOpen(c,id);
                List<Integer> orderIds = new ArrayList<>();
                for (FundingDraft.Item i : d.items) {
                    if (i.quantity <= 0 || i.amount <= 0 || i.rewardName == null)
                        throw new IllegalArgumentException("수량과 금액을 확인하세요.");
                    try (PreparedStatement p = c.prepareStatement(
                            "SELECT order_id,user_id,customer_uid FROM wadiz_orders WHERE merchant_uid=?")) {
                        p.setString(1,i.merchantUid);
                        try (ResultSet r = p.executeQuery()) {
                            if (r.next()) {
                                if (!d.userId.equals(r.getString("user_id"))
                                        || !d.customerUid.equals(r.getString("customer_uid")))
                                    throw new IllegalStateException("중복 주문 식별자");
                                orderIds.add(r.getInt("order_id")); continue;
                            }
                        }
                    }
                    try (PreparedStatement p = c.prepareStatement("INSERT INTO wadiz_orders "
                            + "(product_id,user_id,reward_name,quantity,amount,receiver_name,receiver_phone,address,"
                            + "payment_method,payment_status,customer_uid,merchant_uid) "
                            + "VALUES (?,?,?,?,?,?,?,?,?,'PENDING',?,?)", Statement.RETURN_GENERATED_KEYS)) {
                        p.setInt(1,i.productId); p.setString(2,d.userId); p.setString(3,i.rewardName);
                        p.setInt(4,i.quantity); p.setLong(5,i.amount); p.setString(6,name);
                        p.setString(7,phone); p.setString(8,address); p.setString(9,d.method); p.setString(10,d.customerUid);
                        p.setString(11,i.merchantUid); p.executeUpdate();
                        try (ResultSet r = p.getGeneratedKeys()) {
                            if (!r.next()) throw new SQLException("주문 번호 생성 실패");
                            orderIds.add(r.getInt(1));
                        }
                    }
                    if (i.cartId > 0) {
                        // 주문 화면을 연 뒤 수량이 바뀌었다면 기존 장바구니 항목을 남김.
                        try (PreparedStatement p = c.prepareStatement("DELETE FROM wadiz_cart "
                                + "WHERE cart_id=? AND user_id=? AND product_id=? AND quantity=? AND unit_price * quantity=?")) {
                            p.setInt(1,i.cartId); p.setString(2,d.userId); p.setInt(3,i.productId);
                            p.setInt(4,i.quantity); p.setLong(5,i.amount); p.executeUpdate();
                        }
                    }
                }
                for (int id : ids) totals(c,id);
                c.commit(); return orderIds;
            } catch (Exception e) { c.rollback(); throw e; }
        }
    }
    public boolean cancelPending(int orderId, String userId) throws Exception {
        try (Connection c = open()) {
            c.setAutoCommit(false);
            try {
                int productId;
                try (PreparedStatement p = c.prepareStatement(
                        "SELECT product_id FROM wadiz_orders WHERE order_id=? AND user_id=?")) {
                    p.setInt(1,orderId); p.setString(2,userId);
                    try (ResultSet r = p.executeQuery()) {
                        if (!r.next()) { c.rollback(); return false; }
                        productId = r.getInt(1);
                    }
                }
                lockOpen(c,productId);
                try (PreparedStatement p = c.prepareStatement("UPDATE wadiz_orders SET payment_status='CANCELED' "
                        + "WHERE order_id=? AND user_id=? AND LEFT(merchant_uid,4)='V2P_' AND payment_status='PENDING'")) {
                    p.setInt(1,orderId); p.setString(2,userId);
                    if (p.executeUpdate()!=1) { c.rollback(); return false; }
                }
                totals(c,productId); c.commit(); return true;
            } catch (Exception e) { c.rollback(); throw e; }
        }
    }
    private void closeProjects() throws Exception {
        List<Integer> ids = new ArrayList<>();
        try (Connection c = open(); PreparedStatement p = c.prepareStatement(
                "SELECT p.id FROM wadiz_product p LEFT JOIN wadiz_project_meta m ON m.product_id=p.id "
                + "WHERE p.funding_state='OPEN' AND p.funding_end_at <= " + NOW
                + " AND COALESCE(m.status,'APPROVED')='APPROVED'"); ResultSet r=p.executeQuery()) {
            while(r.next()) ids.add(r.getInt(1));
        }
        for(int id:ids) {
            try(Connection c=open()) {
                c.setAutoCommit(false);
                try {
                    long goal;
                    try(PreparedStatement p=c.prepareStatement("SELECT COALESCE(m.target_amount,1000000) "
                            + "FROM wadiz_product p LEFT JOIN wadiz_project_meta m ON m.product_id=p.id "
                            + "WHERE p.id=? AND p.funding_state='OPEN' AND p.funding_end_at <= " + NOW
                            + " AND COALESCE(m.status,'APPROVED')='APPROVED' FOR UPDATE")) {
                        p.setInt(1,id);
                        try(ResultSet r=p.executeQuery()) {
                            if(!r.next()) {c.rollback(); continue;}
                            goal=r.getLong(1);
                        }
                    }
                    if(goal<=0) throw new IllegalStateException("목표 금액 오류: " + id);
                    long pledged;
                    try(PreparedStatement p=c.prepareStatement("SELECT COALESCE(SUM(amount),0) FROM wadiz_orders "
                            + "WHERE product_id=? AND payment_status IN ('PENDING','SUCCESS')")) {
                        p.setInt(1,id); try(ResultSet r=p.executeQuery()){r.next();pledged=r.getLong(1);}
                    }
                    String result=pledged>=goal?"SUCCESS":"FAILED";
                    try(PreparedStatement p=c.prepareStatement("UPDATE wadiz_product SET funding_state=? WHERE id=?")) {
                        p.setString(1,result);p.setInt(2,id);p.executeUpdate();
                    }
                    if("FAILED".equals(result)) {
                        try(PreparedStatement p=c.prepareStatement("UPDATE wadiz_orders SET payment_status='FUNDING_FAILED' "
                                + "WHERE product_id=? AND payment_status='PENDING'")) {
                            p.setInt(1,id);p.executeUpdate();
                        }
                    }
                    c.commit();
                } catch(Exception e){c.rollback();throw e;}
            }
        }
    }
    public void tick(PortOne api) throws Exception {
        // MySQL의 이름 있는 잠금: 같은 DB에 연결된 여러 톰캣이 동시에 청구하지 않음.
        try(Connection owner=open(); PreparedStatement lock=owner.prepareStatement("SELECT GET_LOCK('sml_funding_test_worker',0)")) {
            try(ResultSet r=lock.executeQuery()) {if(!r.next() || r.getInt(1)!=1)return;}
            try {
                api.value("apiSecret");
                closeProjects();
                List<Bill> bills=new ArrayList<>();
                try(PreparedStatement p=owner.prepareStatement("SELECT o.order_id,o.customer_uid,o.merchant_uid,o.amount,"
                        + "o.reward_name,o.payment_status,o.payment_method FROM wadiz_orders o JOIN wadiz_product p ON p.id=o.product_id "
                        + "WHERE p.funding_state='SUCCESS' AND o.customer_uid IS NOT NULL AND LEFT(o.merchant_uid,4)='V2P_' "
                        + "AND o.payment_status IN ('PENDING','PROCESSING','UNKNOWN') ORDER BY o.order_id");
                        ResultSet r=p.executeQuery()) {
                    while(r.next()) bills.add(new Bill(r));
                }
                
                for(Bill b:bills) {
                    try(PreparedStatement p=owner.prepareStatement("UPDATE wadiz_orders SET payment_status='PROCESSING' "
                            + "WHERE order_id=? AND payment_status='PENDING'")) {
                        p.setInt(1,b.id); if("PENDING".equals(b.state) && p.executeUpdate()!=1)continue;
                    }
                    try {
                        Map<?,?> payment = api.payment(b.merchant);
                        if (payment.isEmpty() && "PENDING".equals(b.state)) {
                            Map<String,Object> body = Map.of("storeId",api.value("storeId"),
                                "channelKey",api.value(b.method),"billingKey",b.customer,"orderName",b.name,
                                "amount",Map.of("total",b.amount),"currency","KRW");
                            api.call("POST","/payments/"+PortOne.segment(b.merchant)+"/billing-key",body);
                            payment = api.payment(b.merchant);
                        }
                        record(b,payment);
                    }
                    catch(Exception e) {
                        setState(b.id,"UNKNOWN",null);
                        System.err.println("결제 결과 확인 필요 order_id="+b.id);
                    }
                }
                assignTestDeliveries(owner);
            } finally {
                try(PreparedStatement p=owner.prepareStatement("SELECT RELEASE_LOCK('sml_funding_test_worker')")) {p.execute();}
            }
        }
    }
    private void assignTestDeliveries(Connection connection) throws SQLException {
        // 현재 UTC 3시간 구간 직후부터 8개의 배송 완료 예정 시각을 사용한다.
        // 날짜별 시작 슬롯을 바꾸고 기존 배정 건수 다음부터 순환한다.
        String sql = "INSERT INTO wadiz_delivery (order_id, carrier_code, tracking_number) "
                + "SELECT pending.order_id, 'dev.track.dummy', "
                + "DATE_FORMAT(TIMESTAMPADD(HOUR, 3 * (1 + MOD(pending.seq - 1 + used.total "
                + "+ CRC32(UTC_DATE()), 8)), "
                + "TIMESTAMPADD(HOUR, 3 * FLOOR(HOUR(UTC_TIMESTAMP()) / 3), UTC_DATE())), "
                + "'%Y-%m-%dT%H:00:00Z') "
                + "FROM (SELECT o.order_id, ROW_NUMBER() OVER (ORDER BY o.paid_at, o.order_id) AS seq "
                + "FROM wadiz_orders o JOIN wadiz_product p ON p.id = o.product_id "
                + "LEFT JOIN wadiz_delivery d ON d.order_id = o.order_id "
                + "WHERE p.funding_state = 'SUCCESS' AND o.payment_status = 'SUCCESS' "
                + "AND LEFT(o.merchant_uid, 4) = 'V2P_' AND o.customer_uid IS NOT NULL "
                + "AND o.paid_at <= DATE_SUB(" + NOW + ", INTERVAL 6 HOUR) "
                + "AND d.order_id IS NULL) pending "
                + "CROSS JOIN (SELECT COUNT(*) AS total FROM wadiz_delivery "
                + "WHERE carrier_code = 'dev.track.dummy') used";
        try (PreparedStatement statement = connection.prepareStatement(sql)) {
            statement.executeUpdate();
        }
    }

    private void record(Bill b, Map<?,?> payment) throws Exception {
        Object amount = payment.get("amount");
        if (!b.merchant.equals(payment.get("id")) || !"KRW".equals(payment.get("currency"))
                || !(amount instanceof Map) || !(((Map<?,?>)amount).get("total") instanceof Number)
                || ((Number)((Map<?,?>)amount).get("total")).longValue()!=b.amount) {
            setState(b.id,"UNKNOWN",null);
            return;
        }
        Object status = payment.get("status");
        String state = "PAID".equals(status) ? "SUCCESS" : "FAILED".equals(status) ? "FAIL" : "UNKNOWN";
        setState(b.id,state,(String)payment.get("transactionId"));
    }
    private void setState(int id,String state,String imp) throws Exception {
        try(Connection c=open();PreparedStatement p=c.prepareStatement("UPDATE wadiz_orders SET payment_status=?,"
                + "imp_uid=COALESCE(?,imp_uid),paid_at=CASE WHEN ?='SUCCESS' THEN COALESCE(paid_at,"+NOW+") ELSE paid_at END "
                + "WHERE order_id=? AND payment_status IN ('PROCESSING','UNKNOWN')")) {
            p.setString(1,state);p.setString(2,imp);p.setString(3,state);p.setInt(4,id);p.executeUpdate();
        }
    }
    private static class Bill {
        int id; long amount; String customer,merchant,name,state,method;
        Bill(ResultSet r)throws SQLException {
            id=r.getInt(1);customer=r.getString(2);merchant=r.getString(3);
            amount=r.getLong(4);name=r.getString(5);state=r.getString(6);method=r.getString(7);
        }
    }
}
