package wadiz.product.dao;

import java.sql.*;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.regex.Pattern;
import wadiz.common.DBManager;

public class SearchDAO {
    private static final Pattern ALLOWED_KEYWORD = Pattern.compile("[\\p{L}\\p{M}\\p{N}+.#&-]+");
    private static final Pattern REPEATED_CHARACTER = Pattern.compile("(?s)(.)\\1{2,}");
    // LIKE의 와일드카드가 아닌 실제 문자열 포함 여부로 공개 프로젝트를 검증한다.
    private static String catalogMatchSql(String category, String typeFilter) {
        return "SELECT 1 " + ProductDAO.PUBLIC_PROJECT_SQL + ProductDAO.projectFilterSql(category, typeFilter)
                + " AND " + ProductDAO.SEARCH_MATCH_SQL + " LIMIT 1";
    }

    public static String normalizeKeyword(String keyword) {
        return ProductDAO.normalizeSearchKeyword(keyword);
    }

    private static boolean isValidKeyword(String keyword) {
        int length = keyword.codePointCount(0, keyword.length());
        return length >= 2 && keyword.length() <= 100
                && ALLOWED_KEYWORD.matcher(keyword).matches()
                && keyword.codePoints().anyMatch(cp -> Character.isLetter(cp)
                        && !(cp >= 0x1100 && cp <= 0x11FF)
                        && !(cp >= 0x3130 && cp <= 0x318F)
                        && !(cp >= 0xA960 && cp <= 0xA97F)
                        && !(cp >= 0xD7B0 && cp <= 0xD7FF))
                && !REPEATED_CHARACTER.matcher(keyword).matches();
    }

    private boolean matchesCatalog(PreparedStatement stmt, String keyword, String category, String typeFilter) throws SQLException {
        int idx = ProductDAO.bindProjectFilters(stmt, category, typeFilter);
        ProductDAO.bindKeyword(stmt, idx, keyword);
        try (ResultSet rs = stmt.executeQuery()) {
            return rs.next();
        }
    }

    public boolean saveKeyword(String keyword) {
        return saveKeyword(keyword, "ALL", "ALL");
    }

    public boolean saveKeyword(String keyword, String category, String typeFilter) {
        String normalized = normalizeKeyword(keyword);
        if (!isValidKeyword(normalized)) return false;
        String sql = "INSERT INTO wadiz_search_log (keyword) VALUES (?)";

        try (Connection conn = DBManager.getConnection();
             PreparedStatement matchStmt = conn.prepareStatement(catalogMatchSql(category, typeFilter));
             PreparedStatement pstmt = conn.prepareStatement(sql)) {

            if (!matchesCatalog(matchStmt, normalized, category, typeFilter)) return false;
            pstmt.setString(1, normalized);
            return pstmt.executeUpdate() == 1;

        } catch (Exception e) {
            e.printStackTrace();
            return false;
        }
    }
    
    public List<String> getPopularKeywords() throws Exception {

        List<String> list = new ArrayList<>();
        Map<String, Long> counts = new HashMap<>();

        String sql = "SELECT keyword, COUNT(*) AS search_count "
                   + "FROM wadiz_search_log "
                   + "WHERE searched_at BETWEEN NOW() - INTERVAL 30 MINUTE AND NOW() "
                   + "GROUP BY keyword";

        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql);
             PreparedStatement matchStmt = conn.prepareStatement(catalogMatchSql("ALL", "ALL"))) {

            // 기존 기록도 동일한 규칙으로 다시 검증하며, 원본 로그는 수정하지 않는다.
            try (ResultSet rs = pstmt.executeQuery()) {
                while (rs.next()) {
                    String keyword = normalizeKeyword(rs.getString("keyword"));
                    if (isValidKeyword(keyword)) counts.merge(keyword, rs.getLong("search_count"), Long::sum);
                }
            }

            List<Map.Entry<String, Long>> ranked = new ArrayList<>(counts.entrySet());
            ranked.sort(Map.Entry.<String, Long>comparingByValue().reversed()
                    .thenComparing(Map.Entry.comparingByKey()));

            // 유효하지 않은 상위 후보가 있더라도 그 다음 후보를 확인해 최대 10개를 채운다.
            for (Map.Entry<String, Long> entry : ranked) {
                if (matchesCatalog(matchStmt, entry.getKey(), "ALL", "ALL")) list.add(entry.getKey());
                if (list.size() == 10) break;
            }
        }

        return list;
    }
    
    
}
