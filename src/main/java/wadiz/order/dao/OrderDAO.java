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

    public java.util.Map<String, String> getOrderDetail(int orderId) {
        String sql = "SELECT o.*, p.title, p.maker, p.thumbnail_url, p.category, "
                   + "r.completed_amount, r.completed_at, p.funding_state, m.status AS project_status, "
                   + "lr.status AS refund_status, lr.refund_type, lr.reason AS refund_reason, "
                   + "lr.handled_by AS refund_handled_by, lr.reject_reason AS refund_reject_reason "
                   + "FROM wadiz_orders o "
                   + "JOIN wadiz_product p ON o.product_id = p.id "
                   + "LEFT JOIN wadiz_project_meta m ON m.product_id = p.id "
                   + "LEFT JOIN wadiz_refund_request lr ON lr.refund_id = ("
                   + "    SELECT MAX(rr.refund_id) FROM wadiz_refund_request rr WHERE rr.order_id = o.order_id"
                   + ") "
                   + "LEFT JOIN ("
                   + "    SELECT order_id, CASE WHEN COUNT(refund_amount)=COUNT(*) THEN SUM(refund_amount) END AS completed_amount, "
                   + "           MAX(refunded_at) AS completed_at "
                   + "    FROM wadiz_refund_request WHERE order_id = ? AND refunded_at IS NOT NULL "
                   + "    GROUP BY order_id"
                   + ") r ON r.order_id = o.order_id WHERE o.order_id = ?";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setInt(1, orderId);
            pstmt.setInt(2, orderId);
            try (ResultSet rs = pstmt.executeQuery()) {
                if (rs.next()) {
                    java.util.Map<String, String> map = new HashMap<String, String>();
                    map.put("fundingState", rs.getString("funding_state"));
                    map.put("projectStatus", rs.getString("project_status"));
                    map.put("refundStatus", rs.getString("refund_status"));
                    map.put("refundType", rs.getString("refund_type"));
                    map.put("refundReason", rs.getString("refund_reason"));
                    map.put("refundHandledBy", rs.getString("refund_handled_by"));
                    map.put("refundRejectReason", rs.getString("refund_reject_reason"));
                    map.put("completedRefundAmount", rs.getString("completed_amount"));
                    map.put("completedRefundAt", rs.getString("completed_at"));
                    map.put("reservedV2", String.valueOf(rs.getString("merchant_uid") != null && rs.getString("merchant_uid").startsWith("V2P_")));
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

 // [마이페이지 확장 1] 내 주문·펀딩 상세 내역 조회 (결제 + 환불 + 배송 송장 + 프로젝트 상태)
    public List<String[]> getDetailedOrdersByUser(String userId) {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT o.order_id, o.product_id, o.reward_name, o.amount, "
                   + "DATE_FORMAT(o.funded_at, '%Y-%m-%d %H:%i') AS f_date, "
                   + "p.title, p.maker, p.thumbnail_url, COALESCE(o.quantity, 1) AS qty, "
                   + "COALESCE(o.payment_method, 'CARD') AS pay_method, "
                   + "COALESCE(o.payment_status, 'SUCCESS') AS pay_status, "
                   + "COALESCE(o.receiver_name, '') AS r_name, COALESCE(o.address, '') AS addr, "
                   + "LEFT(o.merchant_uid, 4) = 'V2P_' AS reserved_v2, "
                   + "COALESCE(p.remaining_day, 0) AS remaining_day, "
                   // --- [실제 테이블 컬럼 기반 추가: 인덱스 15 ~ 22] ---
                   + "COALESCE(d.carrier_code, '') AS carrier_code, "                 // [15] 택배사 코드
                   + "COALESCE(d.tracking_number, '') AS tracking_number, "           // [16] 송장번호 (더미는 UTC 시각)
                   + "COALESCE((SELECT rr.status FROM wadiz_refund_request rr "
                   + "          WHERE rr.order_id = o.order_id "
                   + "          ORDER BY rr.refund_id DESC LIMIT 1), '') AS refund_status, " // [17] 최신 환불 상태
                   + "COALESCE((SELECT rr.reject_reason FROM wadiz_refund_request rr "
                   + "          WHERE rr.order_id = o.order_id "
                   + "          ORDER BY rr.refund_id DESC LIMIT 1), '') AS refund_reject_reason, " // [18] 환불 반려 사유
                   + "COALESCE(r.completed_amount, 0) AS refunded_amount, "           // [19] 환불 완료 총액
                   + "COALESCE(p.funding_state, 'OPEN') AS funding_state, "           // [20] 펀딩 상태
                   + "COALESCE(m.status, 'APPROVED') AS project_status, "             // [21] 프로젝트 상태
                   + "COALESCE(o.schedule_status, '') AS schedule_status "            // [22] 예약결제 상태
                   + "FROM wadiz_orders o "
                   + "JOIN wadiz_product p ON o.product_id = p.id "
                   + "LEFT JOIN wadiz_project_meta m ON m.product_id = p.id "
                   + "LEFT JOIN wadiz_delivery d ON d.order_id = o.order_id "
                   + "LEFT JOIN ("
                   + "    SELECT order_id, SUM(refund_amount) AS completed_amount "
                   + "    FROM wadiz_refund_request "
                   + "    WHERE refunded_at IS NOT NULL "
                   + "    GROUP BY order_id"
                   + ") r ON r.order_id = o.order_id "
                   + "WHERE o.user_id = ? "
                   + "ORDER BY o.order_id DESC";

        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, userId);
            try (ResultSet rs = pstmt.executeQuery()) {
                while (rs.next()) {
                    String[] row = new String[23];
                    row[0]  = String.valueOf(rs.getInt("order_id"));
                    row[1]  = String.valueOf(rs.getInt("product_id"));
                    row[2]  = rs.getString("reward_name");
                    row[3]  = String.valueOf(rs.getLong("amount"));
                    row[4]  = rs.getString("f_date");
                    row[5]  = rs.getString("title");
                    row[6]  = rs.getString("maker");
                    row[7]  = rs.getString("thumbnail_url");
                    row[8]  = String.valueOf(rs.getInt("qty"));
                    row[9]  = rs.getString("pay_method");
                    row[10] = rs.getString("pay_status");
                    row[11] = rs.getString("r_name");
                    row[12] = rs.getString("addr");
                    row[13] = String.valueOf(rs.getBoolean("reserved_v2"));

                    int remDay = rs.getInt("remaining_day");
                    String endDate = java.time.LocalDate.now().plusDays(Math.max(0, remDay)).toString();
                    row[14] = (remDay > 0) ? (endDate + " (D-" + remDay + ")") : (endDate + " (종료)");

                    row[15] = rs.getString("carrier_code");
                    row[16] = rs.getString("tracking_number");
                    row[17] = rs.getString("refund_status");
                    row[18] = rs.getString("refund_reject_reason");
                    row[19] = String.valueOf(rs.getLong("refunded_amount"));
                    row[20] = rs.getString("funding_state");
                    row[21] = rs.getString("project_status");
                    row[22] = rs.getString("schedule_status");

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
