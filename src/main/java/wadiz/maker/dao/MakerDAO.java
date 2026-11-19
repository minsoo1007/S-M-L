package wadiz.maker.dao;

import java.sql.*;
import java.util.*;
import wadiz.common.DBManager;
import wadiz.product.dto.ProductDTO;

public class MakerDAO {
    // 8. 판매자 신규 프로젝트 등록 (파일 업로드 대용량 이미지까지 100% 호환되도록 컬럼 자동 확장 통합)
    public void createProject(String makerId, String makerName, String title, String category,
                              String productType, int remainingDay, long targetAmount,
                              String coreMessage, String thumbnailUrl) {
        int newId = 900000 + (int)(Math.random() * 99999);
        String prodSql = "INSERT INTO wadiz_product "
                + "(id, title, category, maker, total_amount, achievement_rate, supporters, remaining_day, product_type, core_message, thumbnail_url) "
                + "VALUES (?, ?, ?, ?, 0, 0, 0, ?, ?, ?, ?)";
        String metaSql = "INSERT INTO wadiz_project_meta (product_id, maker_id, target_amount, status) VALUES (?, ?, ?, 'PENDING')";
        try (Connection conn = DBManager.getConnection()) {
            // PC 파일 업로드(Base64 데이터)도 잘리지 않고 저장되도록 thumbnail_url 컬럼을 LONGTEXT로 자동 확장
            try (Statement stmt = conn.createStatement()) {
                stmt.executeUpdate("ALTER TABLE wadiz_product MODIFY COLUMN thumbnail_url LONGTEXT");
            } catch (Exception ignored) {}

            try (PreparedStatement pstmt = conn.prepareStatement(prodSql)) {
                pstmt.setInt(1, newId);
                pstmt.setString(2, title);
                pstmt.setString(3, category);
                pstmt.setString(4, makerName);
                pstmt.setInt(5, remainingDay);
                pstmt.setString(6, productType);
                pstmt.setString(7, coreMessage);
                pstmt.setString(8, thumbnailUrl);
                pstmt.executeUpdate();
            }
            try (PreparedStatement pstmt2 = conn.prepareStatement(metaSql)) {
                pstmt2.setInt(1, newId);
                pstmt2.setString(2, makerId);
                pstmt2.setLong(3, targetAmount);
                pstmt2.executeUpdate();
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // 9. 판매자 내 프로젝트 목록 조회
    public List<ProductDTO> getMakerProjects(String makerId, String makerName) {
        List<ProductDTO> list = new ArrayList<ProductDTO>();
        String sql = "SELECT p.*, COALESCE(m.status, 'APPROVED') AS status, COALESCE(m.target_amount, 1000000) AS target_amount "
                   + "FROM wadiz_product p LEFT JOIN wadiz_project_meta m ON p.id = m.product_id "
                   + "WHERE m.maker_id = ? OR p.maker = ? ORDER BY p.id DESC";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, makerId);
            pstmt.setString(2, makerName);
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
    public boolean requestCancelProject(int productId, String makerId) {
        String sql = "UPDATE wadiz_project_meta m "
                   + "JOIN wadiz_product p ON m.product_id = p.id "
                   + "SET m.status = 'CANCEL_REQ' "
                   + "WHERE m.product_id = ? AND (m.maker_id = ? OR p.maker = ?) AND p.remaining_day > 0";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setInt(1, productId);
            pstmt.setString(2, makerId);
            pstmt.setString(3, makerId);
            return pstmt.executeUpdate() > 0;
        } catch (Exception e) {
            e.printStackTrace();
            return false;
        }
    }

    public boolean requestEditProject(int productId, String makerId, String newTitle, String newCoreMessage) {
        String prodSql = "UPDATE wadiz_product p "
                       + "JOIN wadiz_project_meta m ON p.id = m.product_id "
                       + "SET p.title = ?, p.core_message = ? "
                       + "WHERE p.id = ? AND (m.maker_id = ? OR p.maker = ?) AND p.remaining_day > 0";
        String metaSql = "UPDATE wadiz_project_meta SET status = 'EDIT_REQ' WHERE product_id = ?";
        try (Connection conn = DBManager.getConnection()) {
            int updated = 0;
            try (PreparedStatement ps1 = conn.prepareStatement(prodSql)) {
                ps1.setString(1, newTitle);
                ps1.setString(2, newCoreMessage);
                ps1.setInt(3, productId);
                ps1.setString(4, makerId);
                ps1.setString(5, makerId);
                updated = ps1.executeUpdate();
            }
            if (updated > 0) {
                try (PreparedStatement ps2 = conn.prepareStatement(metaSql)) {
                    ps2.setInt(1, productId);
                    ps2.executeUpdate();
                }
                return true;
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return false;
    }


}
