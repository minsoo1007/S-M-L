package wadiz.admin.dao;

import java.sql.*;
import java.util.*;
import wadiz.common.DBManager;

/** Read-only, paginated settlement view. The legacy settlement/CSV/AI DAO is unchanged. */
public class AdminSettlementListDAO {
    private static final int PAGE_SIZE = 20;
    private static final String KOREA_NOW = "DATE_ADD(UTC_TIMESTAMP(), INTERVAL 9 HOUR)";
    private static final String STATUS = "COALESCE(m.settle_status, 'READY')";
    private static final String STAGE = "CASE "
            + "WHEN p.funding_state = 'SUCCESS' THEN 'SUCCESS' "
            + "WHEN p.funding_state = 'FAILED' THEN 'FAILED' "
            + "WHEN p.funding_state = 'OPEN' AND p.funding_end_at > " + KOREA_NOW + " THEN 'RECRUITING' "
            + "WHEN p.funding_state = 'OPEN' AND p.funding_end_at <= " + KOREA_NOW + " THEN 'CLOSING' "
            + "ELSE 'OTHER' END";
    // Same settlement review condition as AdminAnalyticsDAO; this is a display filter, not an approval mutation.
    private static final String ELIGIBLE = "p.funding_state = 'SUCCESS' AND " + STATUS + " = 'READY' "
            + "AND COALESCE(o.paid_cnt, 0) > 0 AND COALESCE(o.unresolved_cnt, 0) = 0";

    public Map<String, Object> projects(String keyword, boolean eligibleOnly, String stage, String status,
                                       String sort, int page) throws SQLException {
        String from = " FROM wadiz_product p LEFT JOIN wadiz_project_meta m ON p.id = m.product_id "
                + "LEFT JOIN (SELECT product_id, "
                + "SUM(CASE WHEN COALESCE(payment_status, 'SUCCESS') = 'SUCCESS' THEN 1 ELSE 0 END) AS paid_cnt, "
                + "SUM(CASE WHEN COALESCE(payment_status, 'SUCCESS') = 'SUCCESS' THEN amount END) AS real_amt, "
                + "SUM(CASE WHEN payment_status IN ('PENDING','PROCESSING','UNKNOWN','SCHEDULED','READY') THEN 1 ELSE 0 END) AS unresolved_cnt "
                + "FROM wadiz_orders GROUP BY product_id) o ON p.id = o.product_id "
                + "WHERE COALESCE(m.status, 'APPROVED') = 'APPROVED'";
        List<Object> params = new ArrayList<>();
        if (eligibleOnly) from += " AND (" + ELIGIBLE + ")";
        if (!keyword.isEmpty()) {
            from += " AND (INSTR(LOWER(COALESCE(p.title,'')), LOWER(?)) > 0 "
                    + "OR INSTR(LOWER(COALESCE(p.maker,'')), LOWER(?)) > 0 "
                    + "OR CAST(p.id AS CHAR) = ?)";
            Collections.addAll(params, keyword, keyword, keyword);
        }
        if (!stage.isEmpty()) {
            from += " AND (" + STAGE + ") = ?";
            params.add(stage);
        }
        if (!status.isEmpty()) {
            from += " AND " + STATUS + " = ?";
            params.add(status);
        }
        String order;
        switch (sort) {
            case "fundedAsc": order = "fundedAmount ASC, p.id DESC"; break;
            case "achievementDesc": order = "p.achievement_rate DESC, p.id DESC"; break;
            case "achievementAsc": order = "p.achievement_rate ASC, p.id DESC"; break;
            case "settledDesc": order = "m.settled_at IS NULL, m.settled_at DESC, p.id DESC"; break;
            case "settledAsc": order = "m.settled_at IS NULL, m.settled_at ASC, p.id DESC"; break;
            case "idDesc": order = "p.id DESC"; break;
            case "idAsc": order = "p.id ASC"; break;
            default: order = "fundedAmount DESC, p.id DESC";
        }
        // Match existing statement amounts and 20% rounding; mark the old product-total fallback separately.
        String select = "SELECT p.id AS productId, p.title, p.maker, "
                + "COALESCE(o.real_amt, p.total_amount, 0) AS fundedAmount, "
                + "COALESCE(p.achievement_rate, 0) AS achievement, "
                + STATUS + " AS status, " + STAGE + " AS stage, "
                + "COALESCE(o.paid_cnt, 0) AS paidCount, COALESCE(o.unresolved_cnt, 0) AS unresolvedCount, "
                + "(o.real_amt IS NULL) AS usesFallback, CASE WHEN " + ELIGIBLE + " THEN 1 ELSE 0 END AS eligible, "
                + "DATE_FORMAT(TIMESTAMPADD(SECOND, TIMESTAMPDIFF(SECOND, NOW(), " + KOREA_NOW
                + "), m.settled_at), '%Y-%m-%d %H:%i') AS settledAt";

        try (Connection conn = connection()) {
            conn.setReadOnly(true);
            conn.setTransactionIsolation(Connection.TRANSACTION_REPEATABLE_READ);
            conn.setAutoCommit(false);
            long count;
            try (PreparedStatement stmt = conn.prepareStatement("SELECT COUNT(*)" + from)) {
                bind(stmt, params);
                try (ResultSet rs = stmt.executeQuery()) {
                    rs.next();
                    count = rs.getLong(1);
                }
            }
            long pages = Math.max(1, (count + PAGE_SIZE - 1) / PAGE_SIZE);
            long current = Math.min(Math.max(1, page), pages);
            List<Map<String, Object>> rows = new ArrayList<>();
            try (PreparedStatement stmt = conn.prepareStatement(select + from + " ORDER BY " + order + " LIMIT ? OFFSET ?")) {
                bind(stmt, params);
                stmt.setInt(params.size() + 1, PAGE_SIZE);
                stmt.setLong(params.size() + 2, (current - 1) * PAGE_SIZE);
                try (ResultSet rs = stmt.executeQuery()) {
                    while (rs.next()) {
                        long funded = rs.getLong("fundedAmount");
                        long fee = Math.round(funded * 0.20);
                        Map<String, Object> row = new LinkedHashMap<>();
                        row.put("productId", rs.getInt("productId"));
                        row.put("title", rs.getString("title"));
                        row.put("maker", rs.getString("maker"));
                        row.put("fundedAmount", funded);
                        row.put("fee", fee);
                        row.put("payout", funded - fee);
                        row.put("achievement", rs.getInt("achievement"));
                        row.put("status", rs.getString("status"));
                        row.put("stage", rs.getString("stage"));
                        row.put("paidCount", rs.getLong("paidCount"));
                        row.put("unresolvedCount", rs.getLong("unresolvedCount"));
                        row.put("usesFallback", rs.getBoolean("usesFallback"));
                        row.put("eligible", rs.getBoolean("eligible"));
                        row.put("settledAt", rs.getString("settledAt"));
                        rows.add(row);
                    }
                }
            }
            conn.commit();
            Map<String, Object> result = new LinkedHashMap<>();
            result.put("rows", rows);
            result.put("count", count);
            result.put("page", current);
            result.put("pages", pages);
            return result;
        }
    }

    private void bind(PreparedStatement stmt, List<Object> params) throws SQLException {
        for (int i = 0; i < params.size(); i++) stmt.setObject(i + 1, params.get(i));
    }

    private Connection connection() throws SQLException {
        try {
            return DBManager.getConnection();
        } catch (Exception e) {
            throw new SQLException("정산 목록 DB 연결 실패", e);
        }
    }
}
