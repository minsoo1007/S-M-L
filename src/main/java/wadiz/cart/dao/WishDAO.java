package wadiz.cart.dao;

import java.sql.*;
import java.util.*;
import wadiz.common.DBManager;
import wadiz.product.dto.ProductDTO;

public class WishDAO {
    // =========================================================================
    // [확장 기능] 13. 찜 목록 (위시리스트 추가/해제 및 목록 조회)
    // =========================================================================
    public void toggleWish(String userId, int productId) {
        String checkSql = "SELECT wish_id FROM wadiz_wish WHERE user_id = ? AND product_id = ?";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(checkSql)) {
            pstmt.setString(1, userId);
            pstmt.setInt(2, productId);
            try (ResultSet rs = pstmt.executeQuery()) {
                if (rs.next()) {
                    try (PreparedStatement del = conn.prepareStatement("DELETE FROM wadiz_wish WHERE wish_id = ?")) {
                        del.setInt(1, rs.getInt("wish_id"));
                        del.executeUpdate();
                    }
                } else {
                    try (PreparedStatement ins = conn.prepareStatement("INSERT INTO wadiz_wish (user_id, product_id) VALUES (?, ?)")) {
                        ins.setString(1, userId);
                        ins.setInt(2, productId);
                        ins.executeUpdate();
                    }
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    public List<ProductDTO> getWishList(String userId) {
        List<ProductDTO> list = new ArrayList<ProductDTO>();
        String sql = "SELECT p.*, COALESCE(m.status, 'APPROVED') AS status, COALESCE(m.target_amount, 1000000) AS target_amount "
                   + "FROM wadiz_wish w JOIN wadiz_product p ON w.product_id = p.id "
                   + "LEFT JOIN wadiz_project_meta m ON p.id = m.product_id "
                   + "WHERE w.user_id = ? ORDER BY w.wish_id DESC";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, userId);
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
    

}
