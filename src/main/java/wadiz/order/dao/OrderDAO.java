package wadiz.order.dao;

import java.sql.*;
import java.util.*;
import wadiz.common.DBManager;
import wadiz.product.dto.ProductDTO;

public class OrderDAO {
    // 4. 펀딩 참여하기
    public void addFunding(int id, long addAmount) {
        addFunding(id, "guest", "기본 선택 리워드", addAmount);
    }

    public void addFunding(int id, String userId, String rewardName, long addAmount) {
        long addRate = Math.max(1L, addAmount / 10000L);
        String updateSql = "UPDATE wadiz_product SET total_amount = total_amount + ?, supporters = supporters + 1, achievement_rate = achievement_rate + ? WHERE id = ?";
        String orderSql = "INSERT INTO wadiz_orders (product_id, user_id, reward_name, amount) VALUES (?, ?, ?, ?)";

        try (Connection conn = DBManager.getConnection()) {
            try (PreparedStatement pstmt = conn.prepareStatement(updateSql)) {
                pstmt.setLong(1, addAmount);
                pstmt.setInt(2, (int) addRate);
                pstmt.setInt(3, id);
                pstmt.executeUpdate();
            }
            try (PreparedStatement pstmt2 = conn.prepareStatement(orderSql)) {
                pstmt2.setInt(1, id);
                pstmt2.setString(2, userId != null ? userId : "guest");
                pstmt2.setString(3, rewardName != null ? rewardName : "리워드 옵션");
                pstmt2.setLong(4, addAmount);
                pstmt2.executeUpdate();
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    public int createFullOrder(int productId, String userId, String rewardName, int quantity, long amount,
                               String receiverName, String receiverPhone, String address, String paymentMethod, String paymentStatus) {
        int generatedOrderId = 0;
        String orderSql = "INSERT INTO wadiz_orders (product_id, user_id, reward_name, quantity, amount, receiver_name, receiver_phone, address, payment_method, payment_status) "
                        + "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)";
        String updateProdSql = "UPDATE wadiz_product SET total_amount = total_amount + ?, supporters = supporters + 1, achievement_rate = achievement_rate + ? WHERE id = ?";

        try (Connection conn = DBManager.getConnection()) {
            try (PreparedStatement pstmt = conn.prepareStatement(orderSql, Statement.RETURN_GENERATED_KEYS)) {
                pstmt.setInt(1, productId);
                pstmt.setString(2, userId);
                pstmt.setString(3, rewardName);
                pstmt.setInt(4, quantity);
                pstmt.setLong(5, amount);
                pstmt.setString(6, receiverName);
                pstmt.setString(7, receiverPhone);
                pstmt.setString(8, address);
                pstmt.setString(9, paymentMethod);
                pstmt.setString(10, paymentStatus);
                pstmt.executeUpdate();
                try (ResultSet rs = pstmt.getGeneratedKeys()) {
                    if (rs.next()) generatedOrderId = rs.getInt(1);
                }
            }
            if ("SUCCESS".equals(paymentStatus)) {
                long addRate = Math.max(1L, amount / 10000L);
                try (PreparedStatement pstmt2 = conn.prepareStatement(updateProdSql)) {
                    pstmt2.setLong(1, amount);
                    pstmt2.setInt(2, (int) addRate);
                    pstmt2.setInt(3, productId);
                    pstmt2.executeUpdate();
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return generatedOrderId;
    }

    public Map<String, String> getOrderDetail(int orderId) {
        String sql = "SELECT o.*, p.title, p.maker, p.thumbnail_url, p.category, "
                   + "r.completed_amount, r.completed_at, p.funding_state, m.status AS project_status, "
                   + "(SELECT rr.status FROM wadiz_refund_request rr WHERE rr.order_id=o.order_id "
                   + "ORDER BY rr.refund_id DESC LIMIT 1) AS refund_status FROM wadiz_orders o "
                   + "JOIN wadiz_product p ON o.product_id=p.id LEFT JOIN wadiz_project_meta m ON m.product_id=p.id "
                   + "LEFT JOIN (SELECT order_id, CASE WHEN COUNT(refund_amount)=COUNT(*) "
                   + "THEN SUM(refund_amount) END AS completed_amount, MAX(refunded_at) AS completed_at "
                   + "FROM wadiz_refund_request WHERE order_id=? AND refunded_at IS NOT NULL "
                   + "GROUP BY order_id) r ON r.order_id=o.order_id WHERE o.order_id=?";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setInt(1, orderId);
            pstmt.setInt(2, orderId);
            try (ResultSet rs = pstmt.executeQuery()) {
                if (rs.next()) {
                    Map<String, String> map = new HashMap<String, String>();
                    map.put("fundingState", rs.getString("funding_state"));
                    map.put("projectStatus", rs.getString("project_status"));
                    map.put("refundStatus", rs.getString("refund_status"));
                    map.put("completedRefundAmount", rs.getString("completed_amount"));
                    map.put("completedRefundAt", rs.getString("completed_at"));
                    map.put("reservedV2",String.valueOf(rs.getString("merchant_uid") != null && rs.getString("merchant_uid").startsWith("V2P_")));
                    map.put("orderId", String.valueOf(rs.getInt("order_id")));
                    map.put("productId", String.valueOf(rs.getInt("product_id")));
                    map.put("userId", rs.getString("user_id"));
                    map.put("rewardName", rs.getString("reward_name"));
                    map.put("quantity", String.valueOf(rs.getInt("quantity")));
                    map.put("amount", String.valueOf(rs.getLong("amount")));
                    map.put("receiverName", rs.getString("receiver_name") != null ? rs.getString("receiver_name") : "김서포터");
                    map.put("receiverPhone", rs.getString("receiver_phone") != null ? rs.getString("receiver_phone") : "010-1111-2222");
                    map.put("address", rs.getString("address") != null ? rs.getString("address") : "경기도 수원시 영통구 월드컵로");
                    map.put("paymentMethod", rs.getString("payment_method") != null ? rs.getString("payment_method") : "CARD");
                    map.put("paymentStatus", rs.getString("payment_status") != null ? rs.getString("payment_status") : "SUCCESS");
                    map.put("fundedAt", String.valueOf(rs.getTimestamp("funded_at")));
                    map.put("title", rs.getString("title"));
                    map.put("maker", rs.getString("maker"));
                    map.put("thumbnailUrl", rs.getString("thumbnail_url"));
                    map.put("category", rs.getString("category"));
                    return map;
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return null;
    }

 // [마이페이지 확장 1] 내 주문·펀딩 상세 내역 조회
    public List<String[]> getDetailedOrdersByUser(String userId) {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT o.order_id, o.product_id, o.reward_name, o.amount, DATE_FORMAT(o.funded_at, '%Y-%m-%d %H:%i') AS f_date, "
                   + "p.title, p.maker, p.thumbnail_url, COALESCE(o.quantity, 1) AS qty, "
                   + "COALESCE(o.payment_method, 'CARD') AS pay_method, COALESCE(o.payment_status, 'SUCCESS') AS pay_status, "
                   + "COALESCE(o.receiver_name, '') AS r_name, COALESCE(o.address, '') AS addr, LEFT(o.merchant_uid,4)='V2P_' AS reserved_v2, "
                   + "COALESCE(p.remaining_day, 0) AS remaining_day "
                   + "FROM wadiz_orders o JOIN wadiz_product p ON o.product_id = p.id "
                   + "WHERE o.user_id = ? ORDER BY o.order_id DESC";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, userId);
            try (ResultSet rs = pstmt.executeQuery()) {
                while (rs.next()) {
                    String[] row = new String[15];
                    row[0] = String.valueOf(rs.getInt("order_id"));
                    row[1] = String.valueOf(rs.getInt("product_id"));
                    row[2] = rs.getString("reward_name");
                    row[3] = String.valueOf(rs.getLong("amount"));
                    row[4] = rs.getString("f_date");
                    row[5] = rs.getString("title");
                    row[6] = rs.getString("maker");
                    row[7] = rs.getString("thumbnail_url");
                    row[8] = String.valueOf(rs.getInt("qty"));
                    row[9] = rs.getString("pay_method");
                    row[10] = rs.getString("pay_status");
                    row[11] = rs.getString("r_name");
                    row[12] = rs.getString("addr");
                    row[13] = String.valueOf(rs.getBoolean("reserved_v2"));
                    
                    // [추가] 펀딩 종료일 계산 (탭 3과 동일한 방식)
                    int remDay = rs.getInt("remaining_day");
                    String endDate = java.time.LocalDate.now().plusDays(Math.max(0, remDay)).toString();
                    row[14] = (remDay > 0) ? (endDate + " (D-" + remDay + ")") : (endDate + " (종료)");
                    
                    list.add(row);
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    // [보완 2] 펀딩 주문 취소 및 프로젝트 모금액 · 서포터 수 · 달성률 자동 차감
    public boolean cancelOrder(int orderId, String userId) {
        String selectSql = "SELECT product_id, amount, COALESCE(payment_status, 'SUCCESS') AS status, merchant_uid "
                         + "FROM wadiz_orders WHERE order_id = ? AND user_id = ?";
        String updateOrderSql = "UPDATE wadiz_orders SET payment_status = 'CANCELED' WHERE order_id = ?";
        String updateProdSql = "UPDATE wadiz_product SET "
                             + "total_amount = GREATEST(0, total_amount - ?), "
                             + "supporters = GREATEST(0, supporters - 1), "
                             + "achievement_rate = GREATEST(0, achievement_rate - ?) "
                             + "WHERE id = ?";

        try (Connection conn = DBManager.getConnection()) {
            int productId = 0;
            long amount = 0;
            String currentStatus = "";

            try (PreparedStatement ps = conn.prepareStatement(selectSql)) {
                ps.setInt(1, orderId);
                ps.setString(2, userId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        if (rs.getString("merchant_uid")!=null && rs.getString("merchant_uid").startsWith("V2P_")) return false;
                        productId = rs.getInt("product_id");
                        amount = rs.getLong("amount");
                        currentStatus = rs.getString("status");
                    } else {
                        return false;
                    }
                }
            }

            if ("CANCELED".equalsIgnoreCase(currentStatus)) {
                return false;
            }

            try (PreparedStatement ps2 = conn.prepareStatement(updateOrderSql)) {
                ps2.setInt(1, orderId);
                ps2.executeUpdate();
            }

            if ("SUCCESS".equalsIgnoreCase(currentStatus)) {
                int minusRate = (int) Math.max(1L, amount / 10000L);
                try (PreparedStatement ps3 = conn.prepareStatement(updateProdSql)) {
                    ps3.setLong(1, amount);
                    ps3.setInt(2, minusRate);
                    ps3.setInt(3, productId);
                    ps3.executeUpdate();
                }
            }
            return true;
        } catch (Exception e) {
            e.printStackTrace();
            return false;
        }
    }
    

}
