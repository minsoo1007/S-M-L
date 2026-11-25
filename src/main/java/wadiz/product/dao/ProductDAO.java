package wadiz.product.dao;

import java.sql.*;
import java.util.*;
import wadiz.common.DBManager;
import wadiz.product.dto.ProductDTO;
import wadiz.product.dto.ProjectRankingDTO;

public class ProductDAO {
    // 일반 프로젝트 검색과 인기 검색어 검증이 같은 문자열 비교 조건을 사용한다.
    static final String SEARCH_MATCH_SQL = "(LOCATE(?, LOWER(REPLACE(p.title, ' ', ''))) > 0 "
            + "OR LOCATE(?, LOWER(REPLACE(p.core_message, ' ', ''))) > 0 "
            + "OR LOCATE(?, LOWER(REPLACE(p.maker, ' ', ''))) > 0)";

    static final String PUBLIC_PROJECT_SQL = "FROM wadiz_product p LEFT JOIN wadiz_project_meta m ON p.id = m.product_id "
            + "WHERE COALESCE(m.status, 'APPROVED') = 'APPROVED' ";

    public static String normalizeSearchKeyword(String keyword) {
        return keyword == null ? "" : keyword.replaceAll("(?U)\\s+", "").toLowerCase(Locale.ROOT);
    }

    private static boolean hasCategoryFilter(String category) {
        return category != null && !category.isEmpty() && !"ALL".equals(category);
    }

    static String categoryFilterSql(String category) {
        return hasCategoryFilter(category) ? " AND p.category = ? " : "";
    }

    static int bindCategoryFilter(PreparedStatement stmt, String category) throws SQLException {
        if (hasCategoryFilter(category)) {
            stmt.setString(1, category);
            return 2;
        }
        return 1;
    }

    static void bindKeyword(PreparedStatement stmt, int idx, String keyword) throws SQLException {
        for (int i = 0; i < 3; i++) stmt.setString(idx + i, keyword);
    }

    // 1. 카테고리 목록 조회
    public List<String> getCategories() {
        List<String> cats = new ArrayList<String>();
        String sql = "SELECT p.category FROM wadiz_product p "
                   + "LEFT JOIN wadiz_project_meta m ON p.id = m.product_id "
                   + "WHERE COALESCE(m.status, 'APPROVED') = 'APPROVED' "
                   + "GROUP BY p.category ORDER BY COUNT(*) DESC LIMIT 10";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql);
             ResultSet rs = pstmt.executeQuery()) {
            while (rs.next()) {
                if (rs.getString("category") != null) {
                    cats.add(rs.getString("category"));
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return cats;
    }

    // 2. 메인 페이지 상품 리스트 조회
    public List<ProductDTO> getProductList(String category, String keyword, String sort) {
        return queryProductList(category, keyword, sort, false, false, 60);
    }

    public List<ProductDTO> getMainProductList(String category, String keyword, String sort) {
        if ("amount".equals(sort)) {
            List<ProductDTO> curated = queryProductList(category, keyword, sort, true, true, 3);
            List<ProductDTO> trending = getTrendingProjects(category, keyword);
            Set<Integer> shown = new HashSet<>();
            for (ProductDTO product : curated) shown.add(product.getId());
            for (ProductDTO product : trending) {
                if (shown.add(product.getId())) curated.add(product);
            }
            for (ProductDTO product : getProductList(category, keyword, sort)) {
                if (curated.size() >= 60) break;
                if (shown.add(product.getId())) curated.add(product);
            }
            return curated;
        }
        return getProductList(category, keyword, sort);
    }

    public List<ProductDTO> getTrendingProjects(String category, String keyword) {
        List<ProductDTO> list = new ArrayList<>();
        String normalizedKeyword = normalizeSearchKeyword(keyword);
        StringBuilder sql = new StringBuilder(
            "SELECT p.*, COALESCE(m.status, 'APPROVED') AS status, "
          + "COALESCE(m.target_amount, 1000000) AS target_amount, "
          + "r.recent_amount * 100.0 / GREATEST(1, COALESCE(m.target_amount, 1000000)) AS recent_rate_increase "
          + "FROM wadiz_product p LEFT JOIN wadiz_project_meta m ON p.id = m.product_id "
          + "JOIN (SELECT product_id, SUM(amount) AS recent_amount FROM wadiz_orders "
          + "WHERE funded_at >= DATE_SUB(NOW(), INTERVAL 3 DAY) AND funded_at <= NOW() "
          + "AND payment_status IN ('PENDING','SUCCESS','PROCESSING','UNKNOWN') "
          + "GROUP BY product_id HAVING SUM(amount) > 0) r ON p.id = r.product_id "
          + "WHERE COALESCE(m.status, 'APPROVED') = 'APPROVED' AND p.funding_state = 'OPEN' "
          + "AND p.funding_end_at > DATE_ADD(UTC_TIMESTAMP(), INTERVAL 9 HOUR) ");
        sql.append(categoryFilterSql(category));
        if (!normalizedKeyword.isEmpty()) sql.append(" AND ").append(SEARCH_MATCH_SQL);
        sql.append(" ORDER BY recent_rate_increase DESC, r.recent_amount DESC, p.id ASC LIMIT 2");
        try (Connection conn = DBManager.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql.toString())) {
            int idx = bindCategoryFilter(stmt, category);
            if (!normalizedKeyword.isEmpty()) bindKeyword(stmt, idx, normalizedKeyword);
            try (ResultSet rs = stmt.executeQuery()) {
                while (rs.next()) {
                    ProductDTO product = DBManager.mapRow(rs);
                    product.setFundingState(rs.getString("funding_state"));
                    product.setTrendingRank(list.size() + 1);
                    product.setRecentRateIncrease(rs.getDouble("recent_rate_increase"));
                    list.add(product);
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    private List<ProductDTO> queryProductList(String category, String keyword, String sort,
                                              boolean completedOnly, boolean recentOnly, int limit) {
        List<ProductDTO> list = new ArrayList<ProductDTO>();
        String normalizedKeyword = normalizeSearchKeyword(keyword);
        String now = "DATE_ADD(UTC_TIMESTAMP(), INTERVAL 9 HOUR)";
        String active = "(p.funding_state = 'OPEN' AND p.funding_end_at > " + now + ")";
        String successful = "(p.funding_state = 'SUCCESS' AND p.funding_end_at <= " + now + ")";
        StringBuilder sql = new StringBuilder(
            "SELECT p.*, COALESCE(m.status, 'APPROVED') AS status, COALESCE(m.target_amount, 1000000) AS target_amount "
          + "FROM wadiz_product p LEFT JOIN wadiz_project_meta m ON p.id = m.product_id "
          + "WHERE COALESCE(m.status, 'APPROVED') = 'APPROVED' "
          + "AND "
        );
        if (completedOnly) {
            sql.append(successful);
            if (recentOnly) {
                sql.append(" AND p.funding_end_at >= DATE_SUB(").append(now).append(", INTERVAL 3 DAY)");
            }
        } else {
            sql.append(active);
        }

        sql.append(categoryFilterSql(category));
        if (!normalizedKeyword.isEmpty()) {
            sql.append(" AND ").append(SEARCH_MATCH_SQL);
        }

        if (completedOnly) {
            sql.append(" ORDER BY p.total_amount DESC, p.funding_end_at DESC, p.id DESC ");
        } else if ("rate".equals(sort)) {
            sql.append(" ORDER BY p.achievement_rate DESC, p.total_amount DESC, p.id ASC ");
        } else if ("supporters".equals(sort)) {
            sql.append(" ORDER BY p.supporters DESC, p.total_amount DESC, p.id ASC ");
        } else if ("closing".equals(sort)) {
            sql.append(" ORDER BY p.funding_end_at ASC, p.id ASC ");
        } else {
            sql.append(" ORDER BY p.total_amount DESC ");
        }
        sql.append(" LIMIT ").append(limit);

        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql.toString())) {
            int idx = bindCategoryFilter(pstmt, category);
            if (!normalizedKeyword.isEmpty()) {
                bindKeyword(pstmt, idx, normalizedKeyword);
            }

            try (ResultSet rs = pstmt.executeQuery()) {
                while (rs.next()) {
                    ProductDTO product = DBManager.mapRow(rs);
                    product.setFundingState(rs.getString("funding_state"));
                    list.add(product);
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    public List<ProjectRankingDTO> getTopRankings(boolean byViews, int viewWindowMinutes) throws Exception {
        String metric = byViews ? "v.view_count" : "COALESCE(p.achievement_rate, 0)";
        String recentViews = byViews
                ? "JOIN (SELECT product_id, COUNT(*) AS view_count FROM wadiz_view_log "
                    + "WHERE viewed_at BETWEEN TIMESTAMPADD(MINUTE, ?, CURRENT_TIMESTAMP) AND CURRENT_TIMESTAMP "
                    + "GROUP BY product_id) v ON v.product_id = p.id "
                : "";
        String sql = "SELECT p.id, p.title, " + metric + " AS ranking_value FROM wadiz_product p "
                + "LEFT JOIN wadiz_project_meta m ON p.id = m.product_id "
                + recentViews
                + "WHERE COALESCE(m.status, 'APPROVED') = 'APPROVED' "
                + "ORDER BY ranking_value DESC, p.id ASC LIMIT 5";

        List<ProjectRankingDTO> rankings = new ArrayList<>();
        try (Connection conn = DBManager.getConnection()) {
            if (byViews) {
                DBManager.ensureAdminLogColumns(conn);
            }
            try (PreparedStatement stmt = conn.prepareStatement(sql)) {
                if (byViews) {
                    stmt.setInt(1, -viewWindowMinutes);
                }
                try (ResultSet rs = stmt.executeQuery()) {
                    while (rs.next()) {
                        rankings.add(new ProjectRankingDTO(rs.getInt("id"), rs.getString("title"), rs.getLong("ranking_value")));
                    }
                }
            }
        }
        return rankings;
    }

    // 3. 단건 상품 상세 조회
    public ProductDTO getProductById(int id) {
        String sql = "SELECT p.*, COALESCE(m.status, 'APPROVED') AS status, COALESCE(m.target_amount, 1000000) AS target_amount, "
                   + "(p.funding_state = 'OPEN' AND p.funding_end_at > DATE_ADD(UTC_TIMESTAMP(), INTERVAL 9 HOUR) AND COALESCE(m.status, 'APPROVED') = 'APPROVED') AS funding_open "
                   + "FROM wadiz_product p LEFT JOIN wadiz_project_meta m ON p.id = m.product_id WHERE p.id = ?";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setInt(1, id);
            try (ResultSet rs = pstmt.executeQuery()) {
                if (rs.next()) {
                    ProductDTO product = DBManager.mapRow(rs);
                    product.setFundingState(rs.getString("funding_state"));
                    product.setFundingOpen(rs.getBoolean("funding_open"));
                    java.sql.Timestamp end = rs.getTimestamp("funding_end_at");
                    if (end != null) product.setFundingEndDate(end.toLocalDateTime().toLocalDate());
                    return product;
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return null;
    }

    private ProductDTO mapRelatedProduct(ResultSet rs) throws SQLException {
        ProductDTO relDto = new ProductDTO(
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
            rs.getString("thumbnail_url")
        );
        try {
            int pVal = rs.getInt("price");
            if (!rs.wasNull() && pVal > 0) {
                relDto.setPrice(pVal);
            }
        } catch (SQLException ignored) {}
        return relDto;
    }

    // 연관 프로젝트 가져오기
    public List<ProductDTO> getRelatedProducts(String category, int currentProductId) {
        List<ProductDTO> list = new ArrayList<>();
        String sql = "SELECT * FROM wadiz_product WHERE category = ? AND id != ? ORDER BY achievement_rate DESC LIMIT 8";

        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, category);
            pstmt.setInt(2, currentProductId);
            try (ResultSet rs = pstmt.executeQuery()) {
                while (rs.next()) {
                    list.add(mapRelatedProduct(rs));
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }

        if (list.isEmpty()) {
            String fallbackSql = "SELECT * FROM wadiz_product WHERE id != ? ORDER BY achievement_rate DESC LIMIT 8";
            try (Connection conn = DBManager.getConnection();
                 PreparedStatement pstmt = conn.prepareStatement(fallbackSql)) {
                pstmt.setInt(1, currentProductId);
                try (ResultSet rs = pstmt.executeQuery()) {
                    while (rs.next()) {
                        list.add(mapRelatedProduct(rs));
                    }
                }
            } catch (Exception e) {
                e.printStackTrace();
            }
        }
        return list;
    }

    public List<String[]> getUserNotifications(String userId, String userName, boolean isAdmin) {
        List<String[]> list = new ArrayList<String[]>();
        if (userId == null || userId.trim().isEmpty()) return list;

        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureQnaTable(conn);
            DBManager.ensureAdminLogColumns(conn);
            DBManager.ensureAdminEnterpriseSchema(conn);

            // 1) 관리자인 경우: 신규·수정·취소 심사 대기 + 미답변 문의 알림
            if (isAdmin) {
                String sqlPending = "SELECT p.id, p.title, m.status, DATE_FORMAT(COALESCE(m.updated_at, m.created_at, NOW()), '%m-%d %H:%i') AS dt "
                                  + "FROM wadiz_product p JOIN wadiz_project_meta m ON p.id = m.product_id "
                                  + "WHERE m.status IN ('PENDING', 'EDIT_REQ', 'CANCEL_REQ') ORDER BY p.id DESC LIMIT 5";
                try (PreparedStatement ps = conn.prepareStatement(sqlPending);
                     ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        String st = rs.getString("status");
                        String tag = "EDIT_REQ".equals(st) ? "수정신청" : ("CANCEL_REQ".equals(st) ? "취소신청" : "심사요청");
                        String col = "EDIT_REQ".equals(st) ? "#7950f2" : ("CANCEL_REQ".equals(st) ? "#e03131" : "#f08c00");
                        list.add(new String[]{
                            tag,
                            "[" + rs.getString("title") + "] 관리자 검토가 필요합니다.",
                            "Admin.wa?tab=projects&sub=proj-1",
                            rs.getString("dt"),
                            col
                        });
                    }
                }

                String sqlQnaWait = "SELECT qna_id, title, user_name, DATE_FORMAT(created_at, '%m-%d %H:%i') AS dt "
                                  + "FROM wadiz_qna WHERE COALESCE(status, 'WAITING') = 'WAITING' ORDER BY qna_id DESC LIMIT 3";
                try (PreparedStatement ps = conn.prepareStatement(sqlQnaWait);
                     ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        list.add(new String[]{
                            "미답변문의",
                            rs.getString("user_name") + "님의 1:1 문의 [" + rs.getString("title") + "] 답변 대기 중",
                            "Support.wa?tab=qna",
                            rs.getString("dt"),
                            "#e03131"
                        });
                    }
                }
            }

            // 2) 내가 만든 프로젝트(메이커)에 온 생성·수정·취소 승인/반려 알림 (변경 이력 전부 표시)
            String sqlMakerPush = "SELECT ap.title, ap.message, DATE_FORMAT(ap.sent_at, '%m-%d %H:%i') AS dt "
                                + "FROM wadiz_admin_push ap "
                                + "JOIN wadiz_product p ON ap.target_group = CONCAT('MAKER_', p.id) "
                                + "LEFT JOIN wadiz_project_meta m ON p.id = m.product_id "
                                + "WHERE m.maker_id = ? OR p.maker = ? "
                                + "ORDER BY ap.push_id DESC LIMIT 10";
            try (PreparedStatement ps = conn.prepareStatement(sqlMakerPush)) {
                ps.setString(1, userId);
                ps.setString(2, userName != null ? userName : "");
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        String t = rs.getString("title") != null ? rs.getString("title") : "";
                        String badge = t.contains("반려") ? "심사반려" : (t.contains("취소") ? "취소승인" : (t.contains("수정") ? "수정승인" : "심사승인"));
                        String color = t.contains("반려") ? "#e03131" : (t.contains("취소") ? "#495057" : (t.contains("수정") ? "#7950f2" : "#2b8a3e"));
                        list.add(new String[]{
                            badge,
                            t + " - " + rs.getString("message"),
                            "MyPage.wa?tab=projects",
                            rs.getString("dt"),
                            color
                        });
                    }
                }
            }

            // 3) 내가 참여한 프로젝트의 수정/취소로 인한 예약결제 취소·환불 안내 알림 (구매자용)
            String sqlBuyerPush = "SELECT DISTINCT ap.push_id, ap.title, ap.message, DATE_FORMAT(ap.sent_at, '%m-%d %H:%i') AS dt "
                                + "FROM wadiz_admin_push ap "
                                + "JOIN wadiz_orders o ON ap.target_group = CONCAT('BUYER_', o.product_id) "
                                + "WHERE o.user_id = ? "
                                + "ORDER BY ap.push_id DESC LIMIT 5";
            try (PreparedStatement ps = conn.prepareStatement(sqlBuyerPush)) {
                ps.setString(1, userId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        list.add(new String[]{
                            "환불안내",
                            rs.getString("title") + " - " + rs.getString("message"),
                            "MyPage.wa?tab=orders",
                            rs.getString("dt"),
                            "#e03131"
                        });
                    }
                }
            }

            // 4) 내가 작성한 1:1 문의글에 관리자 답변이 달린 경우
            String sqlMyQna = "SELECT title, DATE_FORMAT(COALESCE(answered_at, created_at), '%m-%d %H:%i') AS dt "
                            + "FROM wadiz_qna WHERE user_id = ? AND status = 'ANSWERED' ORDER BY qna_id DESC LIMIT 3";
            try (PreparedStatement ps = conn.prepareStatement(sqlMyQna)) {
                ps.setString(1, userId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        list.add(new String[]{
                            "답변완료",
                            "작성하신 문의 [" + rs.getString("title") + "]에 고객센터 공식 답변이 등록되었습니다.",
                            "Support.wa?tab=qna",
                            rs.getString("dt"),
                            "#00c4c4"
                        });
                    }
                }
            }

            // 5) 내 최근 펀딩 참여 · 예약 · 취소 · 환불 내역 알림
            String sqlMyOrder = "SELECT o.order_id, p.title, o.amount, COALESCE(o.payment_status, 'SUCCESS') AS st, "
                              + "DATE_FORMAT(o.funded_at, '%m-%d %H:%i') AS dt "
                              + "FROM wadiz_orders o JOIN wadiz_product p ON o.product_id = p.id "
                              + "WHERE o.user_id = ? ORDER BY o.order_id DESC LIMIT 5";
            try (PreparedStatement ps = conn.prepareStatement(sqlMyOrder)) {
                ps.setString(1, userId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        String st = rs.getString("st") != null ? rs.getString("st").toUpperCase() : "SUCCESS";
                        boolean isRefunded = "REFUNDED".equals(st);
                        boolean isCanceled = "CANCELED".equals(st) || "CANCELLED".equals(st);
                        boolean isPending = "PENDING".equals(st) || "SCHEDULED".equals(st);

                        String badge = isRefunded ? "환불완료" : (isCanceled ? "예약취소" : (isPending ? "결제예약" : "펀딩완료"));
                        String desc = isRefunded ? "결제 환불 완료" : (isCanceled ? "예약 결제 취소 완료" : (isPending ? "펀딩 결제 예약 완료" : "펀딩 참여 완료"));
                        String color = (isRefunded || isCanceled) ? "#868e96" : (isPending ? "#0ca678" : "#1971c2");

                        list.add(new String[]{
                            badge,
                            "[" + rs.getString("title") + "] " + String.format("%,d", rs.getLong("amount")) + "원 " + desc,
                            "OrderDetail.wa?order_id=" + rs.getInt("order_id"),
                            rs.getString("dt"),
                            color
                        });
                    }
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    // =========================================================================
    // 19. 메인 페이지 '오픈예정 기대작' 실시간 연동 (PENDING 상태 프로젝트 TOP 3 조회)
    // =========================================================================
    public List<ProductDTO> getComingSoonProjects() {
        List<ProductDTO> list = new ArrayList<ProductDTO>();
        String sql = "SELECT p.*, COALESCE(m.status, 'PENDING') AS status, COALESCE(m.target_amount, 1000000) AS target_amount "
                   + "FROM wadiz_product p JOIN wadiz_project_meta m ON p.id = m.product_id "
                   + "WHERE m.status = 'PENDING' "
                   + "ORDER BY p.id DESC LIMIT 3";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql);
             ResultSet rs = pstmt.executeQuery()) {
            while (rs.next()) {
                list.add(DBManager.mapRow(rs));
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    // =========================================================================
    // 20. AI 추천 도우미용 상품 목록 텍스트 추출 (승인된 인기 상품 TOP 20)
    // =========================================================================
    public String getProductListForAI() {
        StringBuilder sb = new StringBuilder();
        String sql = "SELECT p.id, p.title, p.category, p.remaining_day, p.achievement_rate "
                   + "FROM wadiz_product p "
                   + "LEFT JOIN wadiz_project_meta m ON p.id = m.product_id "
                   + "WHERE COALESCE(m.status, 'APPROVED') = 'APPROVED' "
                   + "AND p.funding_state = 'OPEN' "
                   + "ORDER BY p.achievement_rate DESC LIMIT 20";

        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql);
             ResultSet rs = pstmt.executeQuery()) {
            while (rs.next()) {
                int id = rs.getInt("id");
                String title = rs.getString("title");
                if (title != null) {
                    // 상품명 내부의 대괄호가 마크다운 링크 문법을 깨뜨리지 않도록 치환
                    title = title.replace("[", "「").replace("]", "」");
                }
                String category = rs.getString("category");
                int remDay = rs.getInt("remaining_day");
                int rate = rs.getInt("achievement_rate");

                sb.append(String.format(
                    "- 링크: [%s](Detail.wa?id=%d) | 카테고리: %s | 달성률: %d%% | 남은기간: %d일\n",
                    title, id, category, rate, remDay
                ));
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return sb.toString();
    }
}
