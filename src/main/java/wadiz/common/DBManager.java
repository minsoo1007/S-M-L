package wadiz.common;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import wadiz.product.dto.ProductDTO;

public class DBManager {
    private static final String URL = "jdbc:mysql://localhost:3306/wadiz_db?serverTimezone=UTC&characterEncoding=UTF-8";
    private static final String DB_USER = "root";
    private static final String DB_PASSWORD = "root"; // 본인 MySQL 비밀번호가 있다면 입력해 주세요!

    private static boolean ratingColumnChecked = false;
    private static boolean adminLogTableChecked = false;
    private static boolean qnaTableChecked = false;

    public static Connection getConnection() throws Exception {
        Class.forName("com.mysql.cj.jdbc.Driver");
        return DriverManager.getConnection(URL, DB_USER, DB_PASSWORD);
    }

    public static ProductDTO mapRow(ResultSet rs) throws SQLException {
        return new ProductDTO(
            rs.getInt("id"),
            rs.getString("title"),
            rs.getString("category"),
            rs.getString("maker"),
            rs.getLong("total_amount"),
            rs.getInt("achievement_rate"),
            rs.getInt("supporters"),
            rs.getInt("remaining_day"),
            rs.getString("product_type"),
            rs.getString("core_message"),
            rs.getString("thumbnail_url"),
            rs.getString("status"),
            rs.getLong("target_amount")
        );
    }

    public static void ensureRatingColumn(Connection conn) {
        if (ratingColumnChecked) return;
        ratingColumnChecked = true;
        try (Statement stmt = conn.createStatement()) {
            stmt.executeUpdate("ALTER TABLE wadiz_comment ADD COLUMN rating INT DEFAULT 5");
        } catch (Exception ignored) {
        }
    }

    public static void ensureAdminLogColumns(Connection conn) {
        if (adminLogTableChecked) return;
        adminLogTableChecked = true;
        try (Statement stmt = conn.createStatement()) {
            stmt.executeUpdate("ALTER TABLE wadiz_project_meta ADD COLUMN created_at DATETIME DEFAULT CURRENT_TIMESTAMP");
        } catch (Exception ignored) {}

        try (Statement stmt = conn.createStatement()) {
            stmt.executeUpdate(
                "CREATE TABLE IF NOT EXISTS wadiz_view_log (" +
                "log_id INT AUTO_INCREMENT PRIMARY KEY, " +
                "user_id VARCHAR(50), " +
                "user_name VARCHAR(100), " +
                "product_id INT, " +
                "viewed_at DATETIME DEFAULT CURRENT_TIMESTAMP)"
            );
        } catch (Exception ignored) {}
    }

    public static void ensureQnaTable(Connection conn) {
        if (qnaTableChecked) return;
        qnaTableChecked = true;
        try (Statement stmt = conn.createStatement()) {
            stmt.executeUpdate(
                "CREATE TABLE IF NOT EXISTS wadiz_qna (" +
                "qna_id INT AUTO_INCREMENT PRIMARY KEY, " +
                "category VARCHAR(40) DEFAULT '결제/환불', " +
                "user_id VARCHAR(50), " +
                "user_name VARCHAR(100), " +
                "title VARCHAR(255), " +
                "content TEXT, " +
                "is_secret INT DEFAULT 0, " +
                "answer TEXT, " +
                "status VARCHAR(20) DEFAULT 'WAITING', " +
                "created_at DATETIME DEFAULT CURRENT_TIMESTAMP, " +
                "answered_at DATETIME)"
            );

            try (ResultSet rs = stmt.executeQuery("SELECT COUNT(*) FROM wadiz_qna")) {
                if (rs.next() && rs.getInt(1) == 0) {
                    stmt.executeUpdate(
                        "INSERT INTO wadiz_qna (category, user_id, user_name, title, content, is_secret, answer, status, answered_at) VALUES " +
                        "('결제/환불', 'jaemin', '김재민', '펀딩 결제 취소 후 카드사 환불은 며칠 정도 걸리나요?', '마이페이지에서 방금 펀딩 주문을 취소했는데 실제 카드 승인 취소까지 영업일 기준 며칠이 소요되는지 궁금합니다.', 0, '안녕하세요, S-M-L 고객센터입니다. 마이페이지에서 펀딩 취소를 완료하신 경우 즉시 PG사 승인 취소가 접수되며, 카드사 정책에 따라 영업일 기준 2~4일 이내에 한도 복구 및 환불이 완료됩니다. 감사합니다.', 'ANSWERED', NOW()), " +
                        "('배송/리워드', 'supporter01', '이서연', '기본 배송지 주소를 변경하면 이미 주문한 리워드 배송지도 바뀌나요?', '회원정보 수정에서 기본 주소를 바꿨는데 이전 주문 건에도 자동 반영되는지 확인 부탁드립니다.', 1, '안녕하세요 서포터님! 회원정보의 기본 배송지는 신규 주문서 작성 시 자동 입력되는 주소입니다. 이미 결제하신 주문의 배송지 변경은 [마이페이지 > 주문 상세 내역]에서 확인하시거나 고객센터로 변경 주소를 남겨주시면 즉시 반영해 드립니다.', 'ANSWERED', NOW()), " +
                        "('메이커/입점', 'maker_kim', '박준혁', '신규 프로젝트 심사 제출 후 승인까지 보통 얼마나 걸리나요?', '메이커 스튜디오에서 리워드 프로젝트를 등록해 두었습니다. 심사 완료 일정이 궁금합니다.', 0, NULL, 'WAITING', NULL)"
                    );
                }
            }
        } catch (Exception ignored) {}
    }
}
