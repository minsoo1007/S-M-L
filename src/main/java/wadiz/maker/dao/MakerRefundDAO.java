package wadiz.maker.dao;

import java.sql.*;
import java.util.*;
import wadiz.common.DBManager;
import wadiz.mail.MailService;

public class MakerRefundDAO {
    // Called by the buyer action with its authenticated user ID.
    public boolean request(int orderId, String buyer, boolean changeOfMind, String reason) throws Exception {
        if (reason == null || reason.trim().isEmpty()) throw new IllegalArgumentException("환불 사유가 필요합니다.");
        try (Connection c = DBManager.getConnection()) {
            c.setAutoCommit(false);
            try {
                String eligible = "SELECT o.amount, p.funding_state FROM wadiz_orders o JOIN wadiz_product p ON p.id=o.product_id "
                    + "JOIN wadiz_project_meta m ON m.product_id=p.id WHERE o.order_id=? AND o.user_id=? "
                    + "AND p.funding_state IN ('OPEN','SUCCESS') AND m.status NOT IN ('CANCEL_REQ','CANCELED') "
                    + "AND o.payment_status='SUCCESS' FOR UPDATE";
                long refundAmount;
                try (PreparedStatement q=c.prepareStatement(eligible)) {
                    q.setInt(1,orderId); q.setString(2,buyer);
                    try(ResultSet r=q.executeQuery()) {
                        if(!r.next()) { c.rollback(); return false; }
                        long amount = r.getLong("amount");
                        boolean chargeFee = changeOfMind && "SUCCESS".equals(r.getString("funding_state"));
                        refundAmount = chargeFee ? amount - amount / 5 : amount;
                    }
                }
                String insert="INSERT INTO wadiz_refund_request(order_id,refund_type,reason,refund_amount) "
                    +"SELECT ?,?,?,? WHERE NOT EXISTS (SELECT 1 FROM wadiz_refund_request "
                    +"WHERE order_id=? AND status NOT IN ('REJECTED','CANCELED'))";
                try(PreparedStatement q=c.prepareStatement(insert)){
                    q.setInt(1,orderId); q.setString(2,changeOfMind?"CHANGE_OF_MIND":"SELLER_FAULT");
                    q.setString(3,reason); q.setLong(4,refundAmount); q.setInt(5,orderId);
                    boolean created=q.executeUpdate()==1; c.commit();
                    if(created) MailService.refundRequested(orderId,refundAmount);
                    return created;
                }
            } catch(Exception e){ c.rollback(); throw e; }
        }
    }

    public boolean approve(int project,int refund,String maker,String category) throws Exception {
        String sql="UPDATE wadiz_refund_request r JOIN wadiz_orders o ON r.order_id=o.order_id "
            +"JOIN wadiz_project_meta m ON m.product_id=o.product_id JOIN wadiz_product p ON p.id=m.product_id "
            +"SET r.status='APPROVED',r.handled_by=?,r.handled_at=NOW(),r.refund_amount="
            +"IF(r.refund_type='USER',IF(?='CHANGE_OF_MIND' AND p.funding_state='SUCCESS',o.amount-o.amount DIV 5,o.amount),r.refund_amount), r.refund_type=IF(r.refund_type='USER',?,r.refund_type) "
            +"WHERE r.refund_id=? AND m.product_id=? AND m.maker_id=? AND r.status='PENDING' "
            +"AND (r.refund_type IN ('CHANGE_OF_MIND','SELLER_FAULT') OR (r.refund_type='USER' AND ? IN ('CHANGE_OF_MIND','SELLER_FAULT'))) AND p.funding_state IN ('OPEN','SUCCESS') "
            +"AND o.payment_status='SUCCESS' AND m.status NOT IN ('CANCEL_REQ','CANCELED')";
        try(Connection c=DBManager.getConnection(); PreparedStatement q=c.prepareStatement(sql)){
            q.setString(1,maker); q.setString(2,category); q.setString(3,category);
            q.setInt(4,refund); q.setInt(5,project); q.setString(6,maker); q.setString(7,category);
            boolean approved=q.executeUpdate()==1;
            if(approved) MailService.refundApproved(refund);
            return approved;
        }
    }

    public List<Map<String,Object>> list(int project,String maker) throws Exception {
        String sql="SELECT o.order_id,o.reward_name,o.quantity,o.amount,o.payment_status,o.paid_at,p.funding_state,m.status AS project_status,"
            +"r.refund_id,r.refund_type,r.reason,r.status,r.refund_amount,r.refunded_at "
            +"FROM wadiz_orders o JOIN wadiz_project_meta m ON m.product_id=o.product_id "
            +"JOIN wadiz_product p ON p.id=o.product_id LEFT JOIN wadiz_refund_request r ON r.order_id=o.order_id "
            +"WHERE o.product_id=? AND m.maker_id=? ORDER BY o.order_id DESC,r.refund_id DESC";
        List<Map<String,Object>> rows=new ArrayList<>();
        try(Connection c=DBManager.getConnection(); PreparedStatement q=c.prepareStatement(sql)){
            q.setInt(1,project); q.setString(2,maker);
            try(ResultSet r=q.executeQuery()){
                ResultSetMetaData meta=r.getMetaData();
                while(r.next()){
                    Map<String,Object> row=new HashMap<>();
                    for(int i=1;i<=meta.getColumnCount();i++) row.put(meta.getColumnLabel(i).toLowerCase(Locale.ROOT),r.getObject(i));
                    rows.add(row);
                }
            }
        }
        return rows;
    }
    
    public boolean makerDirectRefund(int projectId, int orderId, String makerId, String reason) throws Exception {
        if (reason == null || reason.trim().isEmpty()) {
            throw new IllegalArgumentException("환불 사유가 필요합니다.");
        }
        try (Connection c = DBManager.getConnection()) {
            c.setAutoCommit(false);
            try {
                String checkSql = "SELECT o.amount FROM wadiz_orders o "
                                + "JOIN wadiz_project_meta m ON m.product_id = o.product_id "
                                + "WHERE o.order_id = ? AND o.product_id = ? AND m.maker_id = ? "
                                + "AND o.payment_status = 'SUCCESS' FOR UPDATE";
                long amount;
                try (PreparedStatement q = c.prepareStatement(checkSql)) {
                    q.setInt(1, orderId);
                    q.setInt(2, projectId);
                    q.setString(3, makerId);
                    try (ResultSet r = q.executeQuery()) {
                        if (!r.next()) { c.rollback(); return false; }
                        amount = r.getLong("amount");
                    }
                }

                // 기존 미완료 환불 요청이 있으면 중복 방지
                String dupSql = "SELECT 1 FROM wadiz_refund_request "
                              + "WHERE order_id = ? AND status NOT IN ('REJECTED', 'CANCELED') LIMIT 1";
                try (PreparedStatement q = c.prepareStatement(dupSql)) {
                    q.setInt(1, orderId);
                    try (ResultSet r = q.executeQuery()) {
                        if (r.next()) { c.rollback(); return false; }
                    }
                }

                String insSql = "INSERT INTO wadiz_refund_request "
                              + "(order_id, refund_type, reason, status, handled_by, handled_at, refund_amount, refunded_at) "
                              + "VALUES (?, 'MAKER_DIRECT', ?, 'REFUNDED', ?, NOW(), ?, NOW())";
                try (PreparedStatement q = c.prepareStatement(insSql)) {
                    q.setInt(1, orderId);
                    q.setString(2, reason.trim());
                    q.setString(3, makerId);
                    q.setLong(4, amount);
                    q.executeUpdate();
                }

                try (PreparedStatement q = c.prepareStatement(
                        "UPDATE wadiz_orders SET payment_status = 'REFUNDED' WHERE order_id = ? AND payment_status = 'SUCCESS'")) {
                    q.setInt(1, orderId);
                    if (q.executeUpdate() != 1) { c.rollback(); return false; }
                }
                
             // 판매자 직권 환불 후 프로젝트 모금액 · 서포터 수 · 달성률 동기화
                try (PreparedStatement q = c.prepareStatement(
                        "UPDATE wadiz_product p SET "
                      + "p.total_amount = (SELECT COALESCE(SUM(amount), 0) FROM wadiz_orders "
                      + "                  WHERE product_id = ? AND payment_status IN ('PENDING', 'SUCCESS', 'PROCESSING', 'UNKNOWN')), "
                      + "p.supporters = (SELECT COUNT(*) FROM wadiz_orders "
                      + "                WHERE product_id = ? AND payment_status IN ('PENDING', 'SUCCESS', 'PROCESSING', 'UNKNOWN')) "
                      + "WHERE p.id = ?")) {
                    q.setInt(1, projectId);
                    q.setInt(2, projectId);
                    q.setInt(3, projectId);
                    q.executeUpdate();
                }
                try (PreparedStatement q = c.prepareStatement(
                        "UPDATE wadiz_product p LEFT JOIN wadiz_project_meta m ON m.product_id = p.id "
                      + "SET p.achievement_rate = CASE WHEN COALESCE(m.target_amount, 0) <= 0 THEN 0 "
                      + "    ELSE LEAST(2147483647, FLOOR(COALESCE(p.total_amount, 0) * 100.0 / m.target_amount)) END "
                      + "WHERE p.id = ?")) {
                    q.setInt(1, projectId);
                    q.executeUpdate();
                }
                c.commit();
                return true;
            } catch (Exception e) {
                c.rollback();
                throw e;
            }
        }
    }
}
