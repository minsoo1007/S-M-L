package wadiz.cart.dao;

import java.sql.*;
import java.util.*;
import wadiz.common.DBManager;
import wadiz.product.dto.ProductDTO;

public class CartDAO {
    // =========================================================================
    // [확장 기능] 11. 장바구니 (담기 / 목록 조회 / 수량 변경 / 삭제)
    // =========================================================================
    public void addToCart(String userId, int productId, String rewardName, int unitPrice, int quantity) {
        String sql = "INSERT INTO wadiz_cart (user_id, product_id, reward_name, unit_price, quantity) VALUES (?, ?, ?, ?, ?)";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, userId);
            pstmt.setInt(2, productId);
            pstmt.setString(3, rewardName);
            pstmt.setInt(4, unitPrice);
            pstmt.setInt(5, quantity);
            pstmt.executeUpdate();
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    public List<String[]> getCartList(String userId) {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT c.cart_id, c.product_id, c.reward_name, c.unit_price, c.quantity, p.title, p.maker, p.thumbnail_url "
                   + "FROM wadiz_cart c JOIN wadiz_product p ON c.product_id = p.id "
                   + "WHERE c.user_id = ? ORDER BY c.cart_id DESC";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, userId);
            try (ResultSet rs = pstmt.executeQuery()) {
                while (rs.next()) {
                    String[] row = new String[8];
                    row[0] = String.valueOf(rs.getInt("cart_id"));
                    row[1] = String.valueOf(rs.getInt("product_id"));
                    row[2] = rs.getString("reward_name");
                    row[3] = String.valueOf(rs.getInt("unit_price"));
                    row[4] = String.valueOf(rs.getInt("quantity"));
                    row[5] = rs.getString("title");
                    row[6] = rs.getString("maker");
                    row[7] = rs.getString("thumbnail_url");
                    list.add(row);
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    public void updateCartQuantity(int cartId, int quantity) {
        String sql = "UPDATE wadiz_cart SET quantity = ? WHERE cart_id = ?";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setInt(1, Math.max(1, quantity));
            pstmt.setInt(2, cartId);
            pstmt.executeUpdate();
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    public void deleteCartItem(int cartId) {
        String sql = "DELETE FROM wadiz_cart WHERE cart_id = ?";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setInt(1, cartId);
            pstmt.executeUpdate();
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    public void clearCart(String userId) {
        String sql = "DELETE FROM wadiz_cart WHERE user_id = ?";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, userId);
            pstmt.executeUpdate();
        } catch (Exception e) {
            e.printStackTrace();
        }
    }


}
