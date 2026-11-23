package wadiz.admin.dao;

import java.sql.*;
import java.time.LocalDate;
import java.util.*;
import wadiz.common.DBManager;

/** Read-only project purchase history, independent of settlement and analytics. */
public class AdminPurchaseDAO {
    private static final int PAGE_SIZE = 20;
    private static final String KOREA_NOW = "DATE_ADD(UTC_TIMESTAMP(), INTERVAL 9 HOUR)";
    // funded_at uses the DB default clock; paid_at and funding_end_at are stored in KST.
    private static final String KOREAN_ORDER_DATE =
            "TIMESTAMPADD(SECOND, TIMESTAMPDIFF(SECOND, NOW(), " + KOREA_NOW + "), o.funded_at)";
    private static final String PAYMENT = "CASE COALESCE(o.payment_status, 'SUCCESS') "
            + "WHEN 'PENDING' THEN '결제 예약' WHEN 'SCHEDULED' THEN '결제 예약' WHEN 'READY' THEN '결제 예약' "
            + "WHEN 'PROCESSING' THEN '청구 중' WHEN 'SUCCESS' THEN '결제 완료' "
            + "WHEN 'FAIL' THEN '결제 실패' WHEN 'FUNDING_FAILED' THEN '미청구 종료' "
            + "WHEN 'REFUNDED' THEN '환불 완료' WHEN 'CANCELED' THEN '예약 취소' "
            + "WHEN 'CANCELLED' THEN '예약 취소' ELSE '확인 필요' END";
    private static final String STAGE = "CASE WHEN p.id IS NULL THEN '삭제된 프로젝트' "
            + "WHEN COALESCE(m.status, 'APPROVED') <> 'APPROVED' THEN '기타' "
            + "WHEN p.funding_state = 'SUCCESS' THEN '달성 종료' "
            + "WHEN p.funding_state = 'FAILED' THEN '미달성 종료' "
            + "WHEN p.funding_state = 'OPEN' AND p.funding_end_at > " + KOREA_NOW + " THEN '모집 중' "
            + "WHEN p.funding_state = 'OPEN' AND p.funding_end_at <= " + KOREA_NOW + " THEN '마감 처리 중' "
            + "ELSE '기타' END";

    public Map<String, Object> projects(String keyword, String stage, String payment, String sort, int page,
                                       boolean includeEmpty)
            throws SQLException {
        // Default to projects with history, including orders whose project no longer exists.
        String ids = (includeEmpty ? "SELECT id AS product_id FROM wadiz_product UNION " : "")
                + "SELECT DISTINCT product_id FROM wadiz_orders WHERE product_id IS NOT NULL";
        String matched = payment.isEmpty() ? "COUNT(*)" : "SUM(CASE WHEN (" + PAYMENT + ") = ? THEN 1 ELSE 0 END)";
        List<Object> params = new ArrayList<>();
        if (!payment.isEmpty()) params.add(payment);
        String from = " FROM (" + ids + ") ids "
                + "LEFT JOIN wadiz_product p ON p.id = ids.product_id "
                + "LEFT JOIN wadiz_project_meta m ON m.product_id = p.id "
                + "LEFT JOIN (SELECT product_id, COUNT(*) AS order_count, "
                + "SUM(CASE WHEN COALESCE(payment_status, 'SUCCESS') = 'SUCCESS' THEN 1 ELSE 0 END) AS paid_count, "
                + "SUM(CASE WHEN COALESCE(payment_status, 'SUCCESS') = 'SUCCESS' THEN amount ELSE 0 END) AS paid_amount, "
                + matched + " AS matched_count "
                + "FROM wadiz_orders o GROUP BY product_id) totals ON totals.product_id = ids.product_id WHERE 1=1";
        if (!keyword.isEmpty()) {
            from += " AND (INSTR(LOWER(COALESCE(p.title, '삭제된 프로젝트')), LOWER(?)) > 0 "
                    + "OR INSTR(LOWER(COALESCE(p.maker,'')), LOWER(?)) > 0 "
                    + "OR CAST(ids.product_id AS CHAR) = ?)";
            Collections.addAll(params, keyword, keyword, keyword);
        }
        if (!stage.isEmpty()) {
            from += " AND (" + STAGE + ") = ?";
            params.add(stage);
        }
        if (!payment.isEmpty()) {
            // The KPI columns remain whole-project totals; this filter selects matching projects.
            from += " AND totals.matched_count > 0";
        }
        String order;
        switch (sort) {
            case "orders": order = "orderCount DESC, productId DESC"; break;
            case "paid": order = "paidCount DESC, productId DESC"; break;
            case "amount": order = "paidAmount DESC, productId DESC"; break;
            case "oldest": order = "productId ASC"; break;
            default: order = "productId DESC";
        }
        String select = "SELECT ids.product_id AS productId, COALESCE(p.title, '삭제된 프로젝트') AS title, "
                + "COALESCE(p.maker, '-') AS maker, " + STAGE + " AS stage, "
                + "COALESCE(totals.order_count, 0) AS orderCount, COALESCE(totals.paid_count, 0) AS paidCount, "
                + "COALESCE(totals.paid_amount, 0) AS paidAmount, "
                + "COALESCE(totals.matched_count, 0) AS matchedCount";
        return queryPage(select, from, params, order, page, null);
    }

    public Map<String, Object> orders(int productId, String keyword, String payment, String reward,
                                      LocalDate fromDate, LocalDate toDate, String sort, int page)
            throws SQLException {
        String from = " FROM wadiz_orders o LEFT JOIN wadiz_user u ON u.user_id = o.user_id "
                + "WHERE o.product_id = ?";
        List<Object> params = new ArrayList<>();
        params.add(productId);
        if (!keyword.isEmpty()) {
            from += " AND (CAST(o.order_id AS CHAR) = ? OR INSTR(LOWER(COALESCE(u.name,'')), LOWER(?)) > 0 "
                    + "OR INSTR(LOWER(COALESCE(o.user_id,'')), LOWER(?)) > 0 "
                    + "OR INSTR(LOWER(COALESCE(o.receiver_name,'')), LOWER(?)) > 0)";
            Collections.addAll(params, keyword, keyword, keyword, keyword);
        }
        if (!payment.isEmpty()) {
            from += " AND (" + PAYMENT + ") = ?";
            params.add(payment);
        }
        if (!reward.isEmpty()) {
            from += " AND TRIM(o.reward_name) = ?";
            params.add(reward);
        }
        if (fromDate != null) {
            from += " AND " + KOREAN_ORDER_DATE + " >= ?";
            params.add(java.sql.Date.valueOf(fromDate));
        }
        if (toDate != null) {
            from += " AND DATE(" + KOREAN_ORDER_DATE + ") <= ?";
            params.add(java.sql.Date.valueOf(toDate));
        }
        String order;
        switch (sort) {
            case "oldest": order = "o.funded_at ASC, o.order_id ASC"; break;
            case "amount": order = "o.amount DESC, o.order_id DESC"; break;
            case "amountAsc": order = "o.amount ASC, o.order_id DESC"; break;
            default: order = "o.funded_at DESC, o.order_id DESC";
        }
        String select = "SELECT o.order_id AS orderId, o.user_id AS userId, "
                + "COALESCE(u.name, o.receiver_name, o.user_id) AS customer, o.reward_name AS reward, "
                + "COALESCE(o.quantity, 1) AS quantity, o.amount AS amount, "
                + "COALESCE(o.payment_method, 'CARD') AS method, " + PAYMENT + " AS payment, "
                + "DATE_FORMAT(" + KOREAN_ORDER_DATE + ", '%Y-%m-%d %H:%i:%s') AS orderedAt, "
                + "DATE_FORMAT(o.paid_at, '%Y-%m-%d %H:%i:%s') AS paidAt, "
                + "o.receiver_name AS receiver, o.receiver_phone AS phone, o.address AS address";
        return queryPage(select, from, params, order, page, productId);
    }

    private Map<String, Object> queryPage(String select, String from, List<Object> params, String order, int page,
                                         Integer rewardProductId)
            throws SQLException {
        List<Map<String, Object>> rows = new ArrayList<>();
        try (Connection conn = connection()) {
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
            try (PreparedStatement stmt = conn.prepareStatement(select + from + " ORDER BY " + order + " LIMIT ? OFFSET ?")) {
                bind(stmt, params);
                stmt.setInt(params.size() + 1, PAGE_SIZE);
                stmt.setLong(params.size() + 2, (current - 1) * PAGE_SIZE);
                try (ResultSet rs = stmt.executeQuery()) {
                    ResultSetMetaData meta = rs.getMetaData();
                    while (rs.next()) {
                        Map<String, Object> row = new LinkedHashMap<>();
                        for (int col = 1; col <= meta.getColumnCount(); col++) {
                            row.put(meta.getColumnLabel(col), rs.getObject(col));
                        }
                        rows.add(row);
                    }
                }
            }
            Map<String, Object> result = new LinkedHashMap<>();
            result.put("rows", rows);
            result.put("count", count);
            result.put("page", current);
            result.put("pages", pages);
            if (rewardProductId != null) {
                List<String> rewards = new ArrayList<>();
                String sql = "SELECT DISTINCT TRIM(reward_name) AS reward FROM wadiz_orders "
                        + "WHERE product_id = ? AND TRIM(reward_name) <> '' ORDER BY reward";
                try (PreparedStatement stmt = conn.prepareStatement(sql)) {
                    stmt.setInt(1, rewardProductId);
                    try (ResultSet rs = stmt.executeQuery()) {
                        while (rs.next()) rewards.add(rs.getString("reward"));
                    }
                }
                result.put("rewards", rewards);
            }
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
            throw new SQLException("구매이력 DB 연결 실패", e);
        }
    }
}
