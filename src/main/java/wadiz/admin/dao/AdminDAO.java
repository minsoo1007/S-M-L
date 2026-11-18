package wadiz.admin.dao;

import java.sql.*;
import java.util.*;
import wadiz.common.DBManager;
import wadiz.product.dto.ProductDTO;

public class AdminDAO {
    // 10. 관리자 프로젝트 심사 목록 조회 및 상태 변경
    public List<ProductDTO> getAdminProjects(String statusFilter) {
        List<ProductDTO> list = new ArrayList<ProductDTO>();
        StringBuilder sql = new StringBuilder(
            "SELECT p.*, COALESCE(m.status, 'APPROVED') AS status, COALESCE(m.target_amount, 1000000) AS target_amount "
          + "FROM wadiz_product p LEFT JOIN wadiz_project_meta m ON p.id = m.product_id WHERE 1=1 "
        );
        if (statusFilter != null && !"ALL".equals(statusFilter)) {
            sql.append(" AND COALESCE(m.status, 'APPROVED') = ? ");
        }
        sql.append(" ORDER BY FIELD(COALESCE(m.status, 'APPROVED'), 'PENDING', 'REJECTED', 'APPROVED'), p.id DESC LIMIT 100");

        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql.toString())) {
            if (statusFilter != null && !"ALL".equals(statusFilter)) {
                pstmt.setString(1, statusFilter);
            }
            try (ResultSet rs = pstmt.executeQuery()) {
                while (rs.next()) {
                    list.add(DBManager.mapRow(rs));
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    public void updateProjectStatus(int productId, String status) {
        String sql = "INSERT INTO wadiz_project_meta (product_id, maker_id, status) VALUES (?, 'admin', ?) "
                   + "ON DUPLICATE KEY UPDATE status = ?";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setInt(1, productId);
            pstmt.setString(2, status);
            pstmt.setString(3, status);
            pstmt.executeUpdate();
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    public void deleteProject(int productId) {
        try (Connection conn = DBManager.getConnection()) {
            try (PreparedStatement p1 = conn.prepareStatement("DELETE FROM wadiz_product WHERE id = ?")) {
                p1.setInt(1, productId);
                p1.executeUpdate();
            }
            try (PreparedStatement p2 = conn.prepareStatement("DELETE FROM wadiz_project_meta WHERE product_id = ?")) {
                p2.setInt(1, productId);
                p2.executeUpdate();
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }
    
// [로그 기록] 사용자가 상세 페이지(Detail.wa)를 구경할 때 호출되어 실시간 로그 적재
public void logProductView(String userId, String userName, int productId) {
    String sql = "INSERT INTO wadiz_view_log (user_id, user_name, product_id) VALUES (?, ?, ?)";
    try (Connection conn = DBManager.getConnection()) {
        DBManager.ensureAdminLogColumns(conn);
        try (PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, (userId != null && !userId.isEmpty()) ? userId : "guest");
            pstmt.setString(2, (userName != null && !userName.isEmpty()) ? userName : "비회원(방문자)");
            pstmt.setInt(3, productId);
            pstmt.executeUpdate();
        }
    } catch (Exception e) {
        e.printStackTrace();
    }
}

// [관제 1] 각 프로젝트별 등록 일시(created_at) 맵 조회
public Map<Integer, String> getProjectCreatedDates() {
    Map<Integer, String> map = new HashMap<Integer, String>();
    String sql = "SELECT product_id, DATE_FORMAT(COALESCE(created_at, NOW()), '%Y-%m-%d %H:%i') AS reg_dt FROM wadiz_project_meta";
    try (Connection conn = DBManager.getConnection()) {
        DBManager.ensureAdminLogColumns(conn);
        try (PreparedStatement pstmt = conn.prepareStatement(sql);
             ResultSet rs = pstmt.executeQuery()) {
            while (rs.next()) {
                map.put(rs.getInt("product_id"), rs.getString("reg_dt"));
            }
        }
    } catch (Exception e) {
        e.printStackTrace();
    }
    return map;
}

// [관제 2] 전체 사용자의 펀딩 구매·결제 로그 조회
// 인덱스: [0]orderId, [1]userId, [2]userName, [3]productId, [4]title, [5]rewardName, [6]qty, [7]amount, [8]payMethod, [9]payStatus, [10]fundedAt, [11]address
public List<String[]> getAllOrderLogs() {
    List<String[]> list = new ArrayList<String[]>();
    String sql = "SELECT o.order_id, o.user_id, COALESCE(u.name, o.receiver_name, o.user_id) AS u_name, "
               + "o.product_id, p.title, o.reward_name, COALESCE(o.quantity, 1) AS qty, o.amount, "
               + "COALESCE(o.payment_method, 'CARD') AS pay_method, COALESCE(o.payment_status, 'SUCCESS') AS pay_status, "
               + "DATE_FORMAT(o.funded_at, '%Y-%m-%d %H:%i:%s') AS f_date, COALESCE(o.address, '-') AS addr "
               + "FROM wadiz_orders o "
               + "LEFT JOIN wadiz_product p ON o.product_id = p.id "
               + "LEFT JOIN wadiz_user u ON o.user_id = u.user_id "
               + "ORDER BY o.order_id DESC LIMIT 100";
    try (Connection conn = DBManager.getConnection();
         PreparedStatement pstmt = conn.prepareStatement(sql);
         ResultSet rs = pstmt.executeQuery()) {
        while (rs.next()) {
            String[] row = new String[12];
            row[0] = String.valueOf(rs.getInt("order_id"));
            row[1] = rs.getString("user_id");
            row[2] = rs.getString("u_name");
            row[3] = String.valueOf(rs.getInt("product_id"));
            row[4] = rs.getString("title") != null ? rs.getString("title") : "삭제된 프로젝트";
            row[5] = rs.getString("reward_name");
            row[6] = String.valueOf(rs.getInt("qty"));
            row[7] = String.valueOf(rs.getLong("amount"));
            row[8] = rs.getString("pay_method");
            row[9] = rs.getString("pay_status");
            row[10] = rs.getString("f_date");
            row[11] = rs.getString("addr");
            list.add(row);
        }
    } catch (Exception e) {
        e.printStackTrace();
    }
    return list;
}

// [관제 3] 전체 사용자의 상품 구경(상세페이지 조회) 실시간 로그 조회
// 인덱스: [0]logId, [1]userId, [2]userName, [3]productId, [4]title, [5]category, [6]maker, [7]viewedAt
public List<String[]> getAllViewLogs() {
    List<String[]> list = new ArrayList<String[]>();
    String sql = "SELECT v.log_id, v.user_id, v.user_name, v.product_id, p.title, p.category, p.maker, "
               + "DATE_FORMAT(v.viewed_at, '%Y-%m-%d %H:%i:%s') AS v_date "
               + "FROM wadiz_view_log v "
               + "JOIN wadiz_product p ON v.product_id = p.id "
               + "ORDER BY v.log_id DESC LIMIT 100";
    try (Connection conn = DBManager.getConnection()) {
        DBManager.ensureAdminLogColumns(conn);
        try (PreparedStatement pstmt = conn.prepareStatement(sql);
             ResultSet rs = pstmt.executeQuery()) {
            while (rs.next()) {
                String[] row = new String[8];
                row[0] = String.valueOf(rs.getInt("log_id"));
                row[1] = rs.getString("user_id");
                row[2] = rs.getString("user_name");
                row[3] = String.valueOf(rs.getInt("product_id"));
                row[4] = rs.getString("title");
                row[5] = rs.getString("category");
                row[6] = rs.getString("maker");
                row[7] = rs.getString("v_date");
                list.add(row);
            }
        }
    } catch (Exception e) {
        e.printStackTrace();
    }
    return list;
}

// [관제 4] 전체 프로젝트의 1:1 메이커 문의 및 서포터 리뷰 통합 조회
// 인덱스: [0]commentId, [1]productId, [2]title, [3]userId, [4]userName, [5]rating, [6]content, [7]createdAt
public List<String[]> getAllCommentLogs() {
    List<String[]> list = new ArrayList<String[]>();
    String sql = "SELECT c.comment_id, c.product_id, p.title, c.user_id, c.user_name, COALESCE(c.rating, 5) AS rating, "
               + "c.content, DATE_FORMAT(c.created_at, '%Y-%m-%d %H:%i:%s') AS c_date "
               + "FROM wadiz_comment c "
               + "LEFT JOIN wadiz_product p ON c.product_id = p.id "
               + "ORDER BY c.comment_id DESC LIMIT 100";
    try (Connection conn = DBManager.getConnection()) {
        DBManager.ensureRatingColumn(conn);
        try (PreparedStatement pstmt = conn.prepareStatement(sql);
             ResultSet rs = pstmt.executeQuery()) {
            while (rs.next()) {
                String[] row = new String[8];
                row[0] = String.valueOf(rs.getInt("comment_id"));
                row[1] = String.valueOf(rs.getInt("product_id"));
                row[2] = rs.getString("title") != null ? rs.getString("title") : "삭제된 프로젝트";
                row[3] = rs.getString("user_id");
                row[4] = rs.getString("user_name");
                row[5] = String.valueOf(rs.getInt("rating"));
                row[6] = rs.getString("content");
                row[7] = rs.getString("c_date");
                list.add(row);
            }
        }
    } catch (Exception e) {
        e.printStackTrace();
    }
    return list;
    }


}
