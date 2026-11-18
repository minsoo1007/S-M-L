package wadiz.product.dao;

import java.sql.*;
import java.util.*;
import wadiz.common.DBManager;
import wadiz.product.dto.ProductDTO;

public class CommentDAO {
    // =========================================================================
    // 7. 상세페이지 리뷰(별점 + 응원 댓글) 등록, 조회, 삭제 (wadiz_comment 테이블)
    // =========================================================================
    public void addComment(int productId, String userId, String userName, String content) {
        addReview(productId, userId, userName, 5, content);
    }

    public void addReview(int productId, String userId, String userName, int rating, String content) {
        String sql = "INSERT INTO wadiz_comment (product_id, user_id, user_name, rating, content) VALUES (?, ?, ?, ?, ?)";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureRatingColumn(conn);
            try (PreparedStatement pstmt = conn.prepareStatement(sql)) {
                pstmt.setInt(1, productId);
                pstmt.setString(2, userId);
                pstmt.setString(3, userName);
                pstmt.setInt(4, rating);
                pstmt.setString(5, content);
                pstmt.executeUpdate();
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    public List<String[]> getComments(int productId) {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT comment_id, user_name, user_id, content, DATE_FORMAT(created_at, '%Y-%m-%d %H:%i') AS reg_date, COALESCE(rating, 5) AS rating "
                   + "FROM wadiz_comment WHERE product_id = ? ORDER BY comment_id DESC";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureRatingColumn(conn);
            try (PreparedStatement pstmt = conn.prepareStatement(sql)) {
                pstmt.setInt(1, productId);
                try (ResultSet rs = pstmt.executeQuery()) {
                    while (rs.next()) {
                        String[] row = new String[7];
                        row[0] = rs.getString("user_name");
                        row[1] = rs.getString("user_id");
                        row[2] = rs.getString("content");
                        row[3] = rs.getString("reg_date");
                        row[4] = String.valueOf(rs.getInt("rating"));
                        row[5] = String.valueOf(rs.getInt("comment_id"));
                        row[6] = rs.getString("user_id");
                        list.add(row);
                    }
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    public void deleteReview(int commentId, String userId, boolean isAdmin) {
        String sql = isAdmin 
            ? "DELETE FROM wadiz_comment WHERE comment_id = ?" 
            : "DELETE FROM wadiz_comment WHERE comment_id = ? AND user_id = ?";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setInt(1, commentId);
            if (!isAdmin) {
                pstmt.setString(2, userId);
            }
            pstmt.executeUpdate();
        } catch (Exception e) {
            e.printStackTrace();
        }
    }


}
