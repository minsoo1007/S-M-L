package wadiz.mail;

import java.sql.*;
import java.util.*;
import wadiz.common.DBManager;

final class MailDAO {
    static final class Order {
        String email, title, reward; int id, productId; long amount;
    }
    static final class Project {
        String email, title, settledAt; long goal, paid;
    }
    static final class Refund {
        Order order; long amount; String refundedAt;
    }
    private static final String ORDER_COLUMNS = "o.order_id,o.product_id,u.email,p.title,o.reward_name,o.amount";
    private static final String ORDER_FROM = " FROM wadiz_orders o JOIN wadiz_user u ON u.user_id=o.user_id JOIN wadiz_product p ON p.id=o.product_id ";

    // 호출자가 전달한 트랜잭션 연결은 닫지 않고, 조회 자원만 정리한다.
    @FunctionalInterface private interface Reader<T> { T read(ResultSet r) throws SQLException; }
    private static <T> T query(Connection c, String sql, int id, Reader<T> reader) throws SQLException {
        try (PreparedStatement p=c.prepareStatement(sql)) {
            p.setInt(1,id);
            try (ResultSet r=p.executeQuery()) { return reader.read(r); }
        }
    }
    private static <T> T query(String sql, int id, Reader<T> reader) throws Exception {
        try (Connection c=DBManager.getConnection()) { return query(c,sql,id,reader); }
    }
    private static Order readOrder(ResultSet r) throws SQLException {
        Order o = new Order(); o.id=r.getInt("order_id"); o.productId=r.getInt("product_id");
        o.email=r.getString("email"); o.title=r.getString("title");
        o.reward=r.getString("reward_name"); o.amount=r.getLong("amount"); return o;
    }
    static Order order(int id) throws Exception {
        return query("SELECT "+ORDER_COLUMNS+ORDER_FROM+"WHERE o.order_id=?",id,r->r.next()?readOrder(r):null);
    }
    static Project project(int id, boolean settlement) throws Exception {
        String sql="SELECT p.title,COALESCE(m.target_amount,1000000) AS goal,u.email "
            + (settlement ? ",m.settled_at,(SELECT COALESCE(SUM(o.amount),0) FROM wadiz_orders o WHERE o.product_id=p.id AND COALESCE(o.payment_status,'SUCCESS')='SUCCESS') AS paid " : "")
            + "FROM wadiz_product p LEFT JOIN wadiz_project_meta m ON m.product_id=p.id "
            + "LEFT JOIN wadiz_user u ON u.user_id=m.maker_id AND m.maker_id<>'admin' WHERE p.id=?";
        return query(sql,id,r->{
            if(!r.next())return null; Project v=new Project();v.title=r.getString("title");
            v.goal=r.getLong("goal");v.email=r.getString("email");
            if(settlement){v.paid=r.getLong("paid");v.settledAt=r.getString("settled_at");}return v;
        });
    }
    static Refund refund(int id) throws Exception {
        String sql="SELECT "+ORDER_COLUMNS+",r.refund_amount,r.refunded_at"+ORDER_FROM+"JOIN wadiz_refund_request r ON r.order_id=o.order_id WHERE r.refund_id=?";
        return query(sql,id,r->{
            if(!r.next())return null; Refund v=new Refund();v.order=readOrder(r);v.amount=r.getLong("refund_amount");v.refundedAt=r.getString("refunded_at");return v;
        });
    }
    static String[] shipment(int orderId) throws Exception {
        return query("SELECT carrier_code,tracking_number FROM wadiz_delivery WHERE order_id=?",orderId,
            r->r.next()?new String[]{r.getString(1),r.getString(2)}:new String[]{null,null});
    }
    static List<String> fundingRecipients(Connection c,int productId) throws SQLException {
        String sql="SELECT DISTINCT o.user_id,u.email FROM wadiz_orders o JOIN wadiz_user u ON u.user_id=o.user_id "
            + "WHERE o.product_id=? AND o.payment_status IN ('PENDING','SUCCESS')";
        return query(c,sql,productId,r->{
            List<String> emails=new ArrayList<>(); while(r.next())emails.add(r.getString("email")); return emails;
        });
    }
    static boolean goalReached(Connection c,int productId) throws SQLException {
        return query(c,"SELECT p.total_amount>=GREATEST(1,COALESCE(m.target_amount,1000000)) FROM wadiz_product p LEFT JOIN wadiz_project_meta m ON m.product_id=p.id WHERE p.id=?",productId,r->r.next()&&r.getBoolean(1));
    }
    static boolean settlementPending(Connection c,int productId) throws SQLException {
        return query(c,"SELECT COALESCE(settle_status,'READY') FROM wadiz_project_meta WHERE product_id=?",productId,r->r.next()&&"READY".equals(r.getString(1)));
    }
}
