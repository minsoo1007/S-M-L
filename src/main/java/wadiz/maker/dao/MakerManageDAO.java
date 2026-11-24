package wadiz.maker.dao;

import java.sql.*;
import java.util.*;
import wadiz.common.DBManager;
import wadiz.mail.MailService;
import wadiz.product.dto.ProductDTO;

public class MakerManageDAO {

    // 1. 프로젝트 소유자(본인) 여부 확인
    public boolean isProjectOwner(int productId, String userId, String userName) {
        String sql = "SELECT m.maker_id, p.maker FROM wadiz_product p "
                   + "LEFT JOIN wadiz_project_meta m ON p.id = m.product_id WHERE p.id = ?";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, productId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    String makerId = rs.getString("maker_id");
                    String makerName = rs.getString("maker");
                    if (userId != null && userId.equals(makerId)) return true;
                    if (userName != null && !userName.isEmpty() && userName.equals(makerName)) return true;
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return false;
    }

    // 2. 프로젝트 상세 + 메타 정보 조회
    public ProductDTO getMyProjectDetail(int productId) {
        String sql = "SELECT p.*, COALESCE(m.status, 'APPROVED') AS status, COALESCE(m.target_amount, 1000000) AS target_amount "
                   + "FROM wadiz_product p LEFT JOIN wadiz_project_meta m ON p.id = m.product_id WHERE p.id = ?";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, productId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return DBManager.mapRow(rs);
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return null;
    }

    // 3. 결제 고객 목록 조회
    public List<String[]> getOrderCustomers(int productId) {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT o.order_id, o.user_id, o.reward_name, o.quantity, o.amount, "
                   + "COALESCE(o.receiver_name, o.user_id) AS receiver_name, "
                   + "COALESCE(o.receiver_phone, '-') AS receiver_phone, "
                   + "COALESCE(o.address, '-') AS address, "
                   + "COALESCE(o.payment_method, 'CARD') AS payment_method, "
                   + "COALESCE(o.payment_status, 'SUCCESS') AS payment_status, "
                   + "DATE_FORMAT(o.funded_at, '%Y-%m-%d %H:%i') AS funded_at, "
                   + "COALESCE(s.ship_status, 'FUNDING') AS ship_status "
                   + "FROM wadiz_orders o "
                   + "LEFT JOIN wadiz_order_shipping_status s ON o.order_id = s.order_id "
                   + "WHERE o.product_id = ? ORDER BY o.order_id DESC";
        try (Connection conn = DBManager.getConnection()) {
            ensureShippingStatusTable(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, productId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        list.add(new String[]{
                            String.valueOf(rs.getInt("order_id")),
                            rs.getString("user_id"),
                            rs.getString("reward_name"),
                            String.valueOf(rs.getInt("quantity")),
                            String.valueOf(rs.getLong("amount")),
                            rs.getString("receiver_name"),
                            rs.getString("receiver_phone"),
                            rs.getString("address"),
                            rs.getString("payment_method"),
                            rs.getString("payment_status"),
                            rs.getString("funded_at"),
                            rs.getString("ship_status")
                        });
                    }
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    // 4. 옵션별 제작 필요 수량 집계 (취소/실패 건 제외)
    public List<String[]> getProductionQuantities(int productId) {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT reward_name, SUM(quantity) AS total_qty, COUNT(*) AS order_cnt, SUM(amount) AS total_amt "
                   + "FROM wadiz_orders "
                   + "WHERE product_id = ? AND COALESCE(payment_status, 'SUCCESS') NOT IN ('CANCEL', 'CANCELED', 'FAIL') "
                   + "GROUP BY reward_name ORDER BY total_qty DESC";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, productId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(new String[]{
                        rs.getString("reward_name"),
                        String.valueOf(rs.getInt("total_qty")),
                        String.valueOf(rs.getInt("order_cnt")),
                        String.valueOf(rs.getLong("total_amt"))
                    });
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    // 5. 전체 문의 및 상품 리뷰 조회
    // [0]commentId, [1]userName, [2]userId, [3]content, [4]regDate, [5]rating
    public List<String[]> getAllCommentsAndReviews(int productId) {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT comment_id, user_name, user_id, content, "
                   + "DATE_FORMAT(created_at, '%Y-%m-%d %H:%i') AS reg_date, COALESCE(rating, 5) AS rating "
                   + "FROM wadiz_comment WHERE product_id = ? ORDER BY comment_id DESC";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureRatingColumn(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, productId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        list.add(new String[]{
                            String.valueOf(rs.getInt("comment_id")),
                            rs.getString("user_name"),
                            rs.getString("user_id"),
                            rs.getString("content"),
                            rs.getString("reg_date"),
                            String.valueOf(rs.getInt("rating"))
                        });
                    }
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    // 6. 메이커 1:1 문의/리뷰 답변 등록
    public void addMakerReply(int productId, String makerId, String makerName, String parentId, String targetUser, String replyText) {
        String sql = "INSERT INTO wadiz_comment (product_id, user_id, user_name, rating, content) VALUES (?, ?, ?, 5, ?)";
        String prefix = (parentId != null && !parentId.trim().isEmpty()) ? "[메이커 답변#" + parentId.trim() + "] " : "[메이커 답변] ";
        String content = prefix + "@" + targetUser + " " + replyText;
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureRatingColumn(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, productId);
                ps.setString(2, makerId);
                ps.setString(3, makerName + " (메이커)");
                ps.setString(4, content);
                ps.executeUpdate();
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // 7. 대표 이미지 URL 즉시 변경
    public void updateThumbnail(int productId, String thumbnailUrl) {
        String sql = "UPDATE wadiz_product SET thumbnail_url = ? WHERE id = ?";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, thumbnailUrl);
            ps.setInt(2, productId);
            ps.executeUpdate();
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // 8. 상품 정보 수정 후 수정 신청
    public void submitEditRequest(int productId, String title, String coreMessage, String thumbnailUrl, long targetAmount, int remainingDay, String reason) {
        String sqlProd = "UPDATE wadiz_product SET title = ?, core_message = ?, thumbnail_url = ?, remaining_day = ? WHERE id = ?";
        String sqlMeta = "UPDATE wadiz_project_meta SET target_amount = ?, status = 'EDIT_REQ', reject_reason = ? WHERE product_id = ?";
        try (Connection conn = DBManager.getConnection()) {
            try (PreparedStatement ps1 = conn.prepareStatement(sqlProd)) {
                ps1.setString(1, title);
                ps1.setString(2, coreMessage);
                ps1.setString(3, thumbnailUrl);
                ps1.setInt(4, remainingDay);
                ps1.setInt(5, productId);
                ps1.executeUpdate();
            }
            try (PreparedStatement ps2 = conn.prepareStatement(sqlMeta)) {
                ps2.setLong(1, targetAmount);
                ps2.setString(2, reason);
                ps2.setInt(3, productId);
                ps2.executeUpdate();
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // 9. 프로젝트 취소 신청
    public void submitCancelRequest(int productId, String reason) {
        String sql = "UPDATE wadiz_project_meta SET status = 'CANCEL_REQ', reject_reason = ? WHERE product_id = ?";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, reason);
            ps.setInt(2, productId);
            ps.executeUpdate();
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // 10. 프로젝트 수정/반려 사유 및 메타 기록 조회
    public String[] getProjectMetaInfo(int productId) {
        String[] info = new String[]{"-", "-"};
        String sql = "SELECT COALESCE(reject_reason, '-') AS reason, DATE_FORMAT(created_at, '%Y-%m-%d %H:%i') AS dt "
                   + "FROM wadiz_project_meta WHERE product_id = ?";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, productId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    info[0] = rs.getString("reason");
                    info[1] = rs.getString("dt");
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return info;
    }

    // 11. 상품 총 열람 횟수 조회 (wadiz_view_log 테이블 연동)
    public int getProductViewCount(int productId) {
        String sql = "SELECT COUNT(*) FROM wadiz_view_log WHERE product_id = ?";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminLogColumns(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, productId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) return rs.getInt(1);
                }
            }
        } catch (Exception e) {
            // 테이블 미존재 시 0 반환
        }
        return 0;
    }

    // 12. 최근 열람 로그 20건 조회
    public List<String> getRecentViewLogs(int productId) {
        List<String> logs = new ArrayList<String>();
        String sql = "SELECT DATE_FORMAT(viewed_at, '%Y-%m-%d %H:%i:%s') AS vdt "
                   + "FROM wadiz_view_log WHERE product_id = ? ORDER BY viewed_at DESC LIMIT 20";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminLogColumns(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, productId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        logs.add(rs.getString("vdt"));
                    }
                }
            }
        } catch (Exception e) {
            // 테이블 미존재 시 빈 목록 반환
        }
        return logs;
    }
    
 // =========================================================================
    // 13. 상세 페이지 스토리 & 새소식 테이블 자동 생성 및 CRUD
    // =========================================================================
    private void ensureStoryAndNewsTables(Connection conn) throws SQLException {
        try (Statement st = conn.createStatement()) {
            st.executeUpdate(
                "CREATE TABLE IF NOT EXISTS wadiz_project_story ("
              + "product_id INT PRIMARY KEY, "
              + "story_content TEXT NOT NULL, "
              + "updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP"
              + ") ENGINE=InnoDB DEFAULT CHARSET=utf8mb4"
            );
            st.executeUpdate(
                "CREATE TABLE IF NOT EXISTS wadiz_project_news ("
              + "news_id INT AUTO_INCREMENT PRIMARY KEY, "
              + "product_id INT NOT NULL, "
              + "category VARCHAR(30) DEFAULT '공지', "
              + "title VARCHAR(255) NOT NULL, "
              + "content TEXT NOT NULL, "
              + "created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP"
              + ") ENGINE=InnoDB DEFAULT CHARSET=utf8mb4"
            );
        }
    }

    public String getCustomStory(int productId) {
        String sql = "SELECT story_content FROM wadiz_project_story WHERE product_id = ?";
        try (Connection conn = DBManager.getConnection()) {
            ensureStoryAndNewsTables(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, productId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) return rs.getString("story_content");
                }
            }
        } catch (Exception e) { e.printStackTrace(); }
        return null;
    }

    public void saveCustomStory(int productId, String storyContent) {
        String sql = "INSERT INTO wadiz_project_story (product_id, story_content) VALUES (?, ?) "
                   + "ON DUPLICATE KEY UPDATE story_content = VALUES(story_content)";
        try (Connection conn = DBManager.getConnection()) {
            ensureStoryAndNewsTables(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, productId);
                ps.setString(2, storyContent);
                ps.executeUpdate();
            }
        } catch (Exception e) { e.printStackTrace(); }
    }

    // [0]newsId, [1]category, [2]title, [3]content, [4]createdAt
    public List<String[]> getProjectNews(int productId) {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT news_id, category, title, content, DATE_FORMAT(created_at, '%Y-%m-%d') AS dt "
                   + "FROM wadiz_project_news WHERE product_id = ? ORDER BY news_id DESC";
        try (Connection conn = DBManager.getConnection()) {
            ensureStoryAndNewsTables(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, productId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        list.add(new String[]{
                            String.valueOf(rs.getInt("news_id")),
                            rs.getString("category"),
                            rs.getString("title"),
                            rs.getString("content"),
                            rs.getString("dt")
                        });
                    }
                }
            }
        } catch (Exception e) { e.printStackTrace(); }
        return list;
    }

    public void addProjectNews(int productId, String category, String title, String content) {
        String sql = "INSERT INTO wadiz_project_news (product_id, category, title, content) VALUES (?, ?, ?, ?)";
        try (Connection conn = DBManager.getConnection()) {
            ensureStoryAndNewsTables(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, productId);
                ps.setString(2, category);
                ps.setString(3, title);
                ps.setString(4, content);
                ps.executeUpdate();
            }
        } catch (Exception e) { e.printStackTrace(); }
    }

    public void deleteProjectNews(int productId, int newsId) {
        String sql = "DELETE FROM wadiz_project_news WHERE product_id = ? AND news_id = ?";
        try (Connection conn = DBManager.getConnection()) {
            ensureStoryAndNewsTables(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, productId);
                ps.setInt(2, newsId);
                ps.executeUpdate();
            }
        } catch (Exception e) { e.printStackTrace(); }
    }
    
    private void ensureShippingStatusTable(Connection conn) throws SQLException {
        try (Statement st = conn.createStatement()) {
            st.executeUpdate(
                "CREATE TABLE IF NOT EXISTS wadiz_order_shipping_status ("
              + "order_id INT PRIMARY KEY, "
              + "ship_status VARCHAR(20) DEFAULT 'FUNDING', "
              + "updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP"
              + ") ENGINE=InnoDB DEFAULT CHARSET=utf8mb4"
            );
        }
    }

    public void updateOrderShippingStatus(int orderId, String shipStatus) {
        updateOrderShippingStatus(orderId, shipStatus, -1);
    }

    public void updateOrderShippingStatus(int orderId, String shipStatus, int projectId) {
        String sql = "INSERT INTO wadiz_order_shipping_status (order_id, ship_status) VALUES (?, ?) "
                   + "ON DUPLICATE KEY UPDATE ship_status = VALUES(ship_status)";
        try (Connection conn = DBManager.getConnection()) {
            ensureShippingStatusTable(conn);
            conn.setAutoCommit(false);
            try {
                String oldStatus = "FUNDING";
                if(projectId > 0) {
                    try (PreparedStatement ps = conn.prepareStatement("SELECT COALESCE(s.ship_status,'FUNDING') FROM wadiz_orders o "
                            + "LEFT JOIN wadiz_order_shipping_status s ON s.order_id=o.order_id WHERE o.order_id=? AND o.product_id=? FOR UPDATE")) {
                        ps.setInt(1,orderId); ps.setInt(2,projectId);
                        try(ResultSet rs=ps.executeQuery()) {
                            if(!rs.next()) {conn.rollback();return;}
                            oldStatus=rs.getString(1);
                        }
                    }
                }
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setInt(1, orderId);
                    ps.setString(2, shipStatus);
                    ps.executeUpdate();
                }
                conn.commit();
                if(projectId>0 && !java.util.Objects.equals(oldStatus,shipStatus)) MailService.shippingChanged(orderId,projectId,shipStatus);
            } catch(Exception e) {conn.rollback();throw e;}
        } catch (Exception e) {
            e.printStackTrace();
        }
    }
}