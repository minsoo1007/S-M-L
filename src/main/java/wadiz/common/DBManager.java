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
    private static boolean adminEnterpriseChecked = false;
    private static boolean projectChangeSchemaChecked = false;

    public static Connection getConnection() throws Exception {
        Class.forName("com.mysql.cj.jdbc.Driver");
        return DriverManager.getConnection(URL, DB_USER, DB_PASSWORD);
    }

    public static ProductDTO mapRow(ResultSet rs) throws SQLException {
        ProductDTO dto = new ProductDTO(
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
        try {
            int pVal = rs.getInt("price");
            if (!rs.wasNull() && pVal > 0) {
                dto.setPrice(pVal);
            }
        } catch (SQLException ignored) {}
        return dto;
    }

    public static void ensureRatingColumn(Connection conn) {
        if (ratingColumnChecked) return;
        ratingColumnChecked = true;
        try (Statement stmt = conn.createStatement()) {
            stmt.executeUpdate("ALTER TABLE wadiz_comment ADD COLUMN rating INT DEFAULT 5");
        } catch (Exception ignored) {
        }
    }

    public static synchronized void ensureAdminLogColumns(Connection conn) {
        if (adminLogTableChecked) return;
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
            adminLogTableChecked = true;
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

    /**
     * [관리자 8대 분류 · 32개 기능용 스키마 자동 보정]
     * 기존 테이블에 필요한 컬럼을 개별 try-catch로 안전하게 추가하고,
     * 감사 로그 / 히어로 배너 / 공지·FAQ / 알림 발송 테이블을 자동 생성합니다.
     */
    public static void ensureAdminEnterpriseSchema(Connection conn) {
    	
        if (adminEnterpriseChecked) return;
        adminEnterpriseChecked = true;
        
        ensureProjectChangeSchema(conn);
        ensureRatingColumn(conn);
        ensureAdminLogColumns(conn);
        ensureQnaTable(conn);

        // 1. wadiz_project_meta 확장 컬럼 (반려사유, 제작공정 STEP1~STEP4, 정산상태, 정산일시)
        String[] alterSqls = {
            "ALTER TABLE wadiz_project_meta ADD COLUMN reject_reason VARCHAR(500) DEFAULT ''",
            "ALTER TABLE wadiz_project_meta ADD COLUMN prod_step VARCHAR(20) DEFAULT 'STEP1'",
            "ALTER TABLE wadiz_project_meta ADD COLUMN settle_status VARCHAR(20) DEFAULT 'READY'",
            "ALTER TABLE wadiz_project_meta ADD COLUMN settled_at DATETIME NULL",
            // 2. wadiz_user CRM 확장 컬럼 (계정상태, 포인트, 쿠폰, 권한, 가입일)
            "ALTER TABLE wadiz_user ADD COLUMN user_status VARCHAR(20) DEFAULT 'ACTIVE'",
            "ALTER TABLE wadiz_user ADD COLUMN point INT DEFAULT 0",
            "ALTER TABLE wadiz_user ADD COLUMN coupon_count INT DEFAULT 0",
            "ALTER TABLE wadiz_user ADD COLUMN role VARCHAR(20) DEFAULT 'USER'",
            "ALTER TABLE wadiz_user ADD COLUMN created_at DATETIME DEFAULT CURRENT_TIMESTAMP"
        };

        for (String sql : alterSqls) {
            try (Statement stmt = conn.createStatement()) {
                stmt.executeUpdate(sql);
            } catch (Exception ignored) {}
        }

        // 3. 작업 감사 로그 테이블 (8-3 작업 감사 로그)
        try (Statement stmt = conn.createStatement()) {
            stmt.executeUpdate(
                "CREATE TABLE IF NOT EXISTS wadiz_admin_audit_log (" +
                "audit_id INT AUTO_INCREMENT PRIMARY KEY, " +
                "admin_id VARCHAR(50) DEFAULT 'admin', " +
                "action_type VARCHAR(40), " +
                "target_type VARCHAR(30), " +
                "target_id VARCHAR(50), " +
                "detail VARCHAR(500), " +
                "created_at DATETIME DEFAULT CURRENT_TIMESTAMP)"
            );
        } catch (Exception ignored) {}

        // 4. 스토어 히어로 배너 테이블 (7-1 히어로 배너)
        try (Statement stmt = conn.createStatement()) {
            stmt.executeUpdate(
                "CREATE TABLE IF NOT EXISTS wadiz_banner (" +
                "banner_id INT AUTO_INCREMENT PRIMARY KEY, " +
                "title VARCHAR(150), " +
                "subtitle VARCHAR(255), " +
                "image_url VARCHAR(500), " +
                "link_url VARCHAR(255), " +
                "display_order INT DEFAULT 1, " +
                "is_active INT DEFAULT 1, " +
                "created_at DATETIME DEFAULT CURRENT_TIMESTAMP)"
            );
            try (ResultSet rs = stmt.executeQuery("SELECT COUNT(*) FROM wadiz_banner")) {
                if (rs.next() && rs.getInt(1) == 0) {
                    stmt.executeUpdate(
                        "INSERT INTO wadiz_banner (title, subtitle, image_url, link_url, display_order, is_active) VALUES " +
                        "('가을 얼리버드 테크 기획전', '최대 40% 슈퍼 얼리버드 리워드 단독 오픈', 'https://images.unsplash.com/photo-1519389950473-47ba0277781c?w=1200', './Main.wa?category=테크·가전', 1, 1), " +
                        "('오늘의 베스트 펀딩 TOP 10', '서포터들이 지금 가장 주목하는 프로젝트', 'https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=1200', './Main.wa', 2, 1)"
                    );
                }
            }
        } catch (Exception ignored) {}

        // 5. 공지사항 / FAQ 테이블 (6-3 공지/FAQ 관리)
        try (Statement stmt = conn.createStatement()) {
            stmt.executeUpdate(
                "CREATE TABLE IF NOT EXISTS wadiz_notice (" +
                "notice_id INT AUTO_INCREMENT PRIMARY KEY, " +
                "notice_type VARCHAR(20) DEFAULT 'NOTICE', " +
                "title VARCHAR(200), " +
                "content TEXT, " +
                "is_pinned INT DEFAULT 0, " +
                "created_at DATETIME DEFAULT CURRENT_TIMESTAMP)"
            );
            try (ResultSet rs = stmt.executeQuery("SELECT COUNT(*) FROM wadiz_notice")) {
                if (rs.next() && rs.getInt(1) == 0) {
                    stmt.executeUpdate(
                        "INSERT INTO wadiz_notice (notice_type, title, content, is_pinned) VALUES " +
                        "('NOTICE', '[안내] 메이커 정산 수수료(20%) 및 정산 일정 안내', '펀딩 종료 후 결제 확정 금액 기준 플랫폼 수수료 20%를 제외한 80%가 메이커 정산 계좌로 지급됩니다.', 1), " +
                        "('FAQ', '[FAQ] 목표 금액 미달성 시 자동 환불 처리 기준', '마감 시점 목표 달성률 100% 미만 프로젝트는 관리자 일괄 환불 승인을 통해 전액 취소 처리됩니다.', 0)"
                    );
                }
            }
        } catch (Exception ignored) {}

        // 6. 관리자 알림(푸시) 발송 이력 테이블 (7-4 알림 발송)
        try (Statement stmt = conn.createStatement()) {
            stmt.executeUpdate(
                "CREATE TABLE IF NOT EXISTS wadiz_admin_push (" +
                "push_id INT AUTO_INCREMENT PRIMARY KEY, " +
                "target_group VARCHAR(40) DEFAULT 'ALL', " +
                "title VARCHAR(150), " +
                "message TEXT, " +
                "sent_by VARCHAR(50) DEFAULT 'admin', " +
                "sent_at DATETIME DEFAULT CURRENT_TIMESTAMP)"
            );
        } catch (Exception ignored) {}
    }
    
    /**
     * [프로젝트 수정·취소 권한 및 변경 이력 보존용 스키마 자동 보정]
     * - wadiz_project_meta: 종료일(end_date), 신청사유(change_reason), 수정일시(updated_at) 추가
     * - wadiz_project_history: 수정/취소 신청·승인·변경 전/후 금액·기간 이력 영구 보존 테이블 생성
     */
    public static void ensureProjectChangeSchema(Connection conn) {
        if (projectChangeSchemaChecked) return;
        projectChangeSchemaChecked = true;

        String[] alters = {
            "ALTER TABLE wadiz_project_meta ADD COLUMN end_date DATE NULL",
            "ALTER TABLE wadiz_project_meta ADD COLUMN change_reason VARCHAR(500) DEFAULT ''",
            "ALTER TABLE wadiz_project_meta ADD COLUMN updated_at DATETIME NULL"
        };
        for (String sql : alters) {
            try (Statement stmt = conn.createStatement()) {
                stmt.executeUpdate(sql);
            } catch (Exception ignored) {}
        }

        try (Statement stmt = conn.createStatement()) {
            stmt.executeUpdate(
                "CREATE TABLE IF NOT EXISTS wadiz_project_history (" +
                "history_id INT AUTO_INCREMENT PRIMARY KEY, " +
                "product_id INT NOT NULL, " +
                "action_type VARCHAR(30) NOT NULL, " +
                "actor_id VARCHAR(50), " +
                "prev_title VARCHAR(255), " +
                "new_title VARCHAR(255), " +
                "prev_target_amount BIGINT DEFAULT 0, " +
                "new_target_amount BIGINT DEFAULT 0, " +
                "prev_total_amount BIGINT DEFAULT 0, " +
                "new_total_amount BIGINT DEFAULT 0, " +
                "prev_remaining_day INT DEFAULT 0, " +
                "new_remaining_day INT DEFAULT 0, " +
                "prev_end_date VARCHAR(20), " +
                "new_end_date VARCHAR(20), " +
                "note VARCHAR(500), " +
                "created_at DATETIME DEFAULT CURRENT_TIMESTAMP)"
            );
        } catch (Exception ignored) {}
    }
}
