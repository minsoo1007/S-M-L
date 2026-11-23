package wadiz.admin.dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.LinkedHashMap;
import wadiz.admin.dto.AdminAnalyticsDTO;
import wadiz.admin.dto.AdminPeriodDTO;
import wadiz.admin.dto.AdminProjectPerformanceDTO;
import wadiz.common.DBManager;

/** 분석 화면 전용 읽기 집계. 목록의 LIMIT 및 화면 필터에 영향을 받지 않는다. */
public class AdminAnalyticsDAO {
    private static final String KOREA_NOW = "DATE_ADD(UTC_TIMESTAMP(), INTERVAL 9 HOUR)";
    private static final String VALID_APPLICATION = "COALESCE(payment_status, 'SUCCESS') IN ('PENDING', 'SUCCESS', 'PROCESSING', 'UNKNOWN')";
    private static final DateTimeFormatter SQL_DATETIME = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");

    /** 선택 기간과 이전 동일 길이 기간을 동일한 기준 시각으로 읽는다. */
    public AdminPeriodDTO getPeriodStats(AdminPeriodDTO.Range range) {
        try (Connection conn = DBManager.getConnection()) {
            conn.setReadOnly(true);
            conn.setTransactionIsolation(Connection.TRANSACTION_REPEATABLE_READ);
            conn.setAutoCommit(false);
            LocalDateTime cutoff;
            int kstOffset;
            // 기본 CURRENT_TIMESTAMP로 기록된 이벤트와 명시적으로 KST로 기록된 paid_at을 구분한다.
            String clockSql = "SELECT DATE_FORMAT(" + KOREA_NOW + ", '%Y-%m-%d %H:%i:%s') AS cutoff, "
                    + "TIMESTAMPDIFF(SECOND, NOW(), " + KOREA_NOW + ") AS kst_offset";
            try (PreparedStatement ps = conn.prepareStatement(clockSql); ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) return null;
                cutoff = LocalDateTime.parse(rs.getString("cutoff"), SQL_DATETIME);
                kstOffset = rs.getInt("kst_offset");
            }
            AdminPeriodDTO.Window current = AdminPeriodDTO.Window.current(range, cutoff);
            AdminPeriodDTO.Window previous = current.previous(range);
            List<AdminPeriodDTO.Daily> currentRows = fillMissingDates(current, queryPeriod(conn, current, kstOffset));
            List<AdminPeriodDTO.Daily> previousRows = previous == null ? new ArrayList<>() : queryPeriod(conn, previous, kstOffset);
            List<AdminPeriodDTO.CategoryPayment> categoryPayments = null;
            try {
                categoryPayments = queryCategoryPayments(conn, current, kstOffset);
            } catch (SQLException e) {
                e.printStackTrace(); // 차트 집계 오류와 기존 기간별 통계 오류를 구분한다.
            }
            List<AdminProjectPerformanceDTO> projectPerformance = null;
            try {
                projectPerformance = queryProjectPerformance(conn, current, kstOffset);
            } catch (SQLException e) {
                e.printStackTrace(); // 상세 성과 표만 조회 실패로 표시한다.
            }
            conn.commit();
            return new AdminPeriodDTO(current, previous, currentRows, previousRows, categoryPayments, projectPerformance);
        } catch (Exception e) {
            e.printStackTrace();
            return null;
        }
    }

    // 서로 다른 이벤트 일자를 한 번에 일별로 집계한다. 각 테이블을 직접 조인하지 않아 중복 합산하지 않는다.
    private List<AdminPeriodDTO.Daily> queryPeriod(Connection conn, AdminPeriodDTO.Window window, int kstOffset) throws SQLException {
        String fundedDate = koreanDate("funded_at", kstOffset);
        String paidDate = "COALESCE(paid_at, " + fundedDate + ")";
        String viewedDate = koreanDate("viewed_at", kstOffset);
        String memberDate = koreanDate("created_at", kstOffset);
        String sql = "SELECT dt, SUM(application_orders) AS application_orders, SUM(application_amount) AS application_amount, "
                + "SUM(payment_orders) AS payment_orders, SUM(payment_amount) AS payment_amount, "
                + "SUM(view_count) AS view_count, SUM(member_count) AS member_count FROM ("
                + "SELECT DATE(" + fundedDate + ") AS dt, COUNT(*) AS application_orders, COALESCE(SUM(amount), 0) AS application_amount, "
                + "0 AS payment_orders, 0 AS payment_amount, 0 AS view_count, 0 AS member_count FROM wadiz_orders "
                + "WHERE " + VALID_APPLICATION + " AND " + dateCondition(fundedDate, window) + " GROUP BY DATE(" + fundedDate + ") "
                + "UNION ALL SELECT DATE(" + paidDate + "), 0, 0, COUNT(*), COALESCE(SUM(amount), 0), 0, 0 FROM wadiz_orders "
                + "WHERE COALESCE(payment_status, 'SUCCESS') = 'SUCCESS' AND " + dateCondition(paidDate, window) + " GROUP BY DATE(" + paidDate + ") "
                + "UNION ALL SELECT DATE(" + viewedDate + "), 0, 0, 0, 0, COUNT(*), 0 FROM wadiz_view_log "
                + "WHERE " + dateCondition(viewedDate, window) + " GROUP BY DATE(" + viewedDate + ") "
                + "UNION ALL SELECT DATE(" + memberDate + "), 0, 0, 0, 0, 0, COUNT(*) FROM wadiz_user "
                + "WHERE " + dateCondition(memberDate, window) + " GROUP BY DATE(" + memberDate + ")"
                + ") daily GROUP BY dt ORDER BY dt";
        List<AdminPeriodDTO.Daily> rows = new ArrayList<>();
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            int index = 1;
            for (int source = 0; source < 4; source++) {
                if (window.getFrom() != null) ps.setString(index++, window.getFrom().format(SQL_DATETIME));
                ps.setString(index++, window.getUntil().format(SQL_DATETIME));
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    rows.add(new AdminPeriodDTO.Daily(LocalDate.parse(rs.getString("dt")), rs.getLong("application_orders"),
                            rs.getLong("application_amount"), rs.getLong("payment_orders"), rs.getLong("payment_amount"),
                            rs.getLong("view_count"), rs.getLong("member_count")));
                }
            }
        }
        return rows;
    }

    private String dateCondition(String column, AdminPeriodDTO.Window window) {
        return (window.getFrom() == null ? "" : column + " >= ? AND ") + column + " < ?";
    }

    private String koreanDate(String column, int kstOffset) {
        return kstOffset == 0 ? column : "TIMESTAMPADD(SECOND, " + kstOffset + ", " + column + ")";
    }

    /** 조회·신청·결제를 각각 프로젝트 단위로 먼저 집계해 중복 합산을 방지한다. */
    private List<AdminProjectPerformanceDTO> queryProjectPerformance(Connection conn, AdminPeriodDTO.Window window, int kstOffset) throws SQLException {
        String viewedDate = koreanDate("viewed_at", kstOffset);
        String fundedDate = koreanDate("funded_at", kstOffset);
        String paidDate = "COALESCE(paid_at, " + fundedDate + ")";
        String sql = "SELECT p.id, p.title, COALESCE(NULLIF(TRIM(p.category), ''), '미분류') AS category_name, "
                + "COALESCE(v.view_count, 0) AS views, COALESCE(a.application_count, 0) AS applications, "
                + "COALESCE(o.payment_count, 0) AS payment_count, COALESCE(o.payment_amount, 0) AS payment_amount, p.achievement_rate "
                + "FROM wadiz_product p "
                + "LEFT JOIN (SELECT product_id, COUNT(*) AS view_count FROM wadiz_view_log WHERE "
                + dateCondition(viewedDate, window) + " GROUP BY product_id) v ON v.product_id = p.id "
                + "LEFT JOIN (SELECT product_id, COUNT(*) AS application_count FROM wadiz_orders WHERE "
                + VALID_APPLICATION + " AND " + dateCondition(fundedDate, window) + " GROUP BY product_id) a ON a.product_id = p.id "
                + "LEFT JOIN (SELECT product_id, COUNT(*) AS payment_count, SUM(amount) AS payment_amount FROM wadiz_orders WHERE "
                + "COALESCE(payment_status, 'SUCCESS') = 'SUCCESS' AND " + dateCondition(paidDate, window) + " GROUP BY product_id) o ON o.product_id = p.id";
        List<AdminProjectPerformanceDTO> rows = new ArrayList<>();
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            int index = 1;
            for (int source = 0; source < 3; source++) {
                if (window.getFrom() != null) ps.setString(index++, window.getFrom().format(SQL_DATETIME));
                ps.setString(index++, window.getUntil().format(SQL_DATETIME));
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    int rate = rs.getInt("achievement_rate");
                    Integer achievement = rs.wasNull() ? null : rate;
                    rows.add(new AdminProjectPerformanceDTO(rs.getInt("id"), rs.getString("title"), rs.getString("category_name"),
                            rs.getLong("views"), rs.getLong("applications"), rs.getLong("payment_count"), rs.getLong("payment_amount"), achievement));
                }
            }
        }
        return rows;
    }

    /** 기존 일별 정상 결제와 같은 기간/결제 상태/기준 시각으로 분류별 금액을 집계한다. */
    private List<AdminPeriodDTO.CategoryPayment> queryCategoryPayments(Connection conn, AdminPeriodDTO.Window window, int kstOffset) throws SQLException {
        String paidDate = "COALESCE(o.paid_at, " + koreanDate("o.funded_at", kstOffset) + ")";
        String category = "COALESCE(NULLIF(TRIM(p.category), ''), '미분류')";
        String sql = "SELECT " + category + " AS category_name, COUNT(*) AS paid_count, COALESCE(SUM(o.amount), 0) AS paid_amount "
                + "FROM wadiz_orders o LEFT JOIN wadiz_product p ON p.id = o.product_id "
                + "WHERE COALESCE(o.payment_status, 'SUCCESS') = 'SUCCESS' AND " + dateCondition(paidDate, window)
                + " GROUP BY " + category + " ORDER BY paid_amount DESC, category_name ASC";
        List<AdminPeriodDTO.CategoryPayment> rows = new ArrayList<>();
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            int index = 1;
            if (window.getFrom() != null) ps.setString(index++, window.getFrom().format(SQL_DATETIME));
            ps.setString(index, window.getUntil().format(SQL_DATETIME));
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) rows.add(new AdminPeriodDTO.CategoryPayment(rs.getString("category_name"), rs.getLong("paid_count"), rs.getLong("paid_amount")));
            }
        }
        return rows;
    }

    /** 심사 상태를 우선 분류하고 승인된 프로젝트만 펀딩 단계로 나눈다. 프로젝트마다 한 상태에만 속한다. */
    public Map<String, Long> getProjectProgress() {
        try (Connection conn = DBManager.getConnection()) {
            return queryProjectProgress(conn, readCutoff(conn));
        } catch (Exception e) {
            e.printStackTrace();
            return null;
        }
    }

    private String readCutoff(Connection conn) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("SELECT DATE_FORMAT(" + KOREA_NOW + ", '%Y-%m-%d %H:%i:%s')");
                ResultSet rs = ps.executeQuery()) {
            if (!rs.next()) throw new SQLException("집계 기준 시각 조회 실패");
            return rs.getString(1);
        }
    }

    private Map<String, Long> queryProjectProgress(Connection conn, String cutoff) throws SQLException {
        Map<String, Long> stages = new LinkedHashMap<>();
        for (String key : new String[] {"PENDING", "EDIT", "CANCEL_REQ", "RECRUITING", "CLOSING", "SUCCESS", "FAILED", "INACTIVE", "OTHER"}) {
            stages.put(key, 0L);
        }
        String sql = "SELECT stage, COUNT(*) AS project_count FROM (SELECT CASE "
                + "WHEN m.status = 'PENDING' THEN 'PENDING' "
                + "WHEN m.status IN ('EDIT_REQ','EDIT_ALLOWED') THEN 'EDIT' "
                + "WHEN m.status = 'CANCEL_REQ' THEN 'CANCEL_REQ' "
                + "WHEN m.status IN ('REJECTED','CANCELED') THEN 'INACTIVE' "
                + "WHEN COALESCE(m.status, 'APPROVED') <> 'APPROVED' THEN 'OTHER' "
                + "WHEN p.funding_state = 'OPEN' AND p.funding_end_at > ? THEN 'RECRUITING' "
                + "WHEN p.funding_state = 'OPEN' AND p.funding_end_at <= ? THEN 'CLOSING' "
                + "WHEN p.funding_state = 'SUCCESS' THEN 'SUCCESS' "
                + "WHEN p.funding_state = 'FAILED' THEN 'FAILED' ELSE 'OTHER' END AS stage "
                + "FROM wadiz_product p LEFT JOIN wadiz_project_meta m ON m.product_id = p.id) project_stages GROUP BY stage";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, cutoff);
            ps.setString(2, cutoff);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) stages.put(rs.getString("stage"), rs.getLong("project_count"));
            }
        }
        return stages;
    }

    // 전체 기간은 실제 첫 기록부터, 제한 기간은 선택한 시작일부터 빈 날을 0으로 채운다.
    static List<AdminPeriodDTO.Daily> fillMissingDates(AdminPeriodDTO.Window window, List<AdminPeriodDTO.Daily> rows) {
        if (window.getFrom() == null && rows.isEmpty()) return rows;
        Map<String, AdminPeriodDTO.Daily> byDate = new LinkedHashMap<>();
        for (AdminPeriodDTO.Daily row : rows) byDate.put(row.getDate(), row);
        LocalDate first = window.getFrom() != null ? window.getFrom().toLocalDate() : LocalDate.parse(rows.get(0).getDate());
        LocalDate last = window.getUntil().toLocalDate();
        List<AdminPeriodDTO.Daily> filled = new ArrayList<>();
        for (LocalDate day = first; !day.isAfter(last); day = day.plusDays(1)) {
            filled.add(byDate.getOrDefault(day.toString(), new AdminPeriodDTO.Daily(day, 0, 0, 0, 0, 0, 0)));
        }
        return filled;
    }

    public AdminAnalyticsDTO getOverview() {
        AdminAnalyticsDTO dto = new AdminAnalyticsDTO();
        // FundingService의 유효 신청 상태와 1차 정상 결제 기준(구 주문 NULL 호환)을 유지한다.
        String valid = "COALESCE(o.payment_status, 'SUCCESS') IN ('PENDING', 'SUCCESS', 'PROCESSING', 'UNKNOWN')";
        String paid = "COALESCE(o.payment_status, 'SUCCESS') = 'SUCCESS'";
        String ordersSql = "SELECT COALESCE(SUM(CASE WHEN " + valid + " THEN o.amount ELSE 0 END), 0) AS application_amt, "
                + "SUM(CASE WHEN " + valid + " THEN 1 ELSE 0 END) AS application_cnt, "
                + "COUNT(*) AS total_orders, SUM(CASE WHEN " + paid + " THEN 1 ELSE 0 END) AS paid_count, "
                + "COALESCE(SUM(CASE WHEN " + paid + " THEN o.amount ELSE 0 END), 0) AS paid_amount, "
                + "SUM(CASE WHEN o.payment_status = 'REFUNDED' THEN 1 ELSE 0 END) AS refund_state_count, "
                + "COALESCE(SUM(CASE WHEN o.payment_status = 'REFUNDED' THEN o.amount ELSE 0 END), 0) AS refund_state_amount, "
                + "SUM(CASE WHEN o.payment_status = 'REFUNDED' AND o.paid_at IS NOT NULL THEN 1 ELSE 0 END) AS refund_paid_count, "
                + "COALESCE(SUM(CASE WHEN o.payment_status = 'REFUNDED' AND o.paid_at IS NOT NULL THEN o.amount ELSE 0 END), 0) AS refund_paid_amount, "
                + "SUM(CASE WHEN o.payment_status IN ('CANCELED','CANCELLED') THEN 1 ELSE 0 END) AS canceled_count, "
                + "SUM(CASE WHEN p.funding_state = 'SUCCESS' AND o.payment_status = 'PENDING' THEN 1 ELSE 0 END) AS bill_pending, "
                + "SUM(CASE WHEN o.payment_status = 'PROCESSING' THEN 1 ELSE 0 END) AS bill_processing, "
                + "SUM(CASE WHEN o.payment_status = 'UNKNOWN' THEN 1 ELSE 0 END) AS bill_unknown, "
                + "SUM(CASE WHEN o.payment_status = 'FAIL' THEN 1 ELSE 0 END) AS bill_failed "
                + "FROM wadiz_orders o LEFT JOIN wadiz_product p ON p.id = o.product_id";

        // 마감 판정과 실제 결제가 끝난 후 READY인 프로젝트만 정산 검토 대상으로 집계한다.
        String projectSql = "SELECT "
                + "SUM(CASE WHEN COALESCE(m.status, 'APPROVED') = 'APPROVED' AND p.funding_state = 'OPEN' "
                + "AND p.funding_end_at > ? THEN 1 ELSE 0 END) AS recruiting, "
                + "SUM(CASE WHEN COALESCE(m.status, 'APPROVED') = 'APPROVED' AND p.funding_state = 'OPEN' "
                + "AND p.funding_end_at <= ? THEN 1 ELSE 0 END) AS closing, "
                + "SUM(CASE WHEN COALESCE(m.status, 'APPROVED') = 'APPROVED' AND p.funding_state = 'SUCCESS' THEN 1 ELSE 0 END) AS funding_success, "
                + "SUM(CASE WHEN COALESCE(m.status, 'APPROVED') = 'APPROVED' AND p.funding_state = 'FAILED' THEN 1 ELSE 0 END) AS funding_failed, "
                + "SUM(CASE WHEN m.status = 'PENDING' THEN 1 ELSE 0 END) AS pending_projects, "
                + "SUM(CASE WHEN m.status = 'EDIT_REQ' THEN 1 ELSE 0 END) AS edit_requests, "
                + "SUM(CASE WHEN m.status = 'CANCEL_REQ' THEN 1 ELSE 0 END) AS cancel_requests, "
                + "SUM(CASE WHEN COALESCE(m.status, 'APPROVED') = 'APPROVED' AND p.funding_state = 'SUCCESS' "
                + "AND COALESCE(m.settle_status, 'READY') = 'READY' AND COALESCE(o.paid_cnt, 0) > 0 "
                + "AND COALESCE(o.unresolved_cnt, 0) = 0 THEN 1 ELSE 0 END) AS settle_review, "
                + "SUM(CASE WHEN m.status = 'CANCEL_REQ' AND COALESCE(o.paid_cnt, 0) > 0 THEN 1 ELSE 0 END) AS paid_cancel, "
                + "SUM(CASE WHEN m.status = 'EDIT_REQ' AND COALESCE(o.affected_cnt, 0) > 0 THEN 1 ELSE 0 END) AS affected_edit, "
                + "SUM(CASE WHEN m.status = 'CANCEL_REQ' AND COALESCE(o.affected_cnt, 0) > 0 THEN 1 ELSE 0 END) AS affected_cancel, "
                + "SUM(CASE WHEN m.status = 'EDIT_REQ' AND COALESCE(o.unresolved_cnt, 0) > 0 THEN 1 ELSE 0 END) AS unresolved_edit, "
                + "SUM(CASE WHEN m.status = 'CANCEL_REQ' AND COALESCE(o.unresolved_cnt, 0) > 0 THEN 1 ELSE 0 END) AS unresolved_cancel "
                + "FROM wadiz_product p LEFT JOIN wadiz_project_meta m ON m.product_id = p.id "
                + "LEFT JOIN (SELECT product_id, "
                + "SUM(CASE WHEN COALESCE(payment_status, 'SUCCESS') = 'SUCCESS' THEN 1 ELSE 0 END) AS paid_cnt, "
                + "SUM(CASE WHEN payment_status IN ('PENDING','PROCESSING','UNKNOWN','SCHEDULED','READY') THEN 1 ELSE 0 END) AS unresolved_cnt, "
                + "SUM(CASE WHEN COALESCE(payment_status, 'SUCCESS') IN ('PENDING','PROCESSING','UNKNOWN','SUCCESS','SCHEDULED','READY') THEN 1 ELSE 0 END) AS affected_cnt "
                + "FROM wadiz_orders GROUP BY product_id) o ON o.product_id = p.id";

        // 기존 FDS/저평점 규칙에 걸린 누적 참고 신호(처리 여부 컬럼이 없으므로 미처리 건수가 아니다).
        String signalsSql = "SELECT "
                + "(SELECT COUNT(*) FROM wadiz_orders o "
                + "LEFT JOIN (SELECT user_id, COUNT(*) AS u_cnt FROM wadiz_orders GROUP BY user_id) uc ON o.user_id = uc.user_id "
                + "WHERE o.amount >= 500000 OR COALESCE(uc.u_cnt, 0) >= 3 OR o.payment_status IN ('REFUNDED','CANCELLED')) AS anomaly_signals, "
                + "(SELECT COUNT(*) FROM wadiz_comment WHERE COALESCE(rating, 5) <= 2) AS low_rating_signals, "
                + "(SELECT COUNT(*) FROM wadiz_qna WHERE status = 'WAITING') AS waiting_qna, "
                + "(SELECT COUNT(*) FROM wadiz_view_log) AS views";

        try (Connection conn = DBManager.getConnection()) {
            conn.setReadOnly(true);
            conn.setTransactionIsolation(Connection.TRANSACTION_REPEATABLE_READ);
            conn.setAutoCommit(false);
            String cutoff = readCutoff(conn);
            dto.setAggregatedAt(cutoff);
            try (PreparedStatement ps = conn.prepareStatement(ordersSql); ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) return null;
                dto.setApplicationAmount(rs.getLong("application_amt"));
                dto.setApplicationOrders(rs.getInt("application_cnt"));
                dto.setTotalOrders(rs.getLong("total_orders"));
                dto.setSuccessfulOrders(rs.getLong("paid_count"));
                dto.setPaymentAmount(rs.getLong("paid_amount"));
                dto.setRefundStateOrders(rs.getLong("refund_state_count"));
                dto.setRefundStateAmount(rs.getLong("refund_state_amount"));
                dto.setRefundWithPaidAtOrders(rs.getLong("refund_paid_count"));
                dto.setRefundWithPaidAtAmount(rs.getLong("refund_paid_amount"));
                dto.setCanceledOrders(rs.getLong("canceled_count"));
                dto.setBillingPending(rs.getInt("bill_pending"));
                dto.setBillingProcessing(rs.getInt("bill_processing"));
                dto.setBillingUnknown(rs.getInt("bill_unknown"));
                dto.setBillingFailed(rs.getInt("bill_failed"));
            }
            try (PreparedStatement ps = conn.prepareStatement(projectSql)) {
                ps.setString(1, cutoff);
                ps.setString(2, cutoff);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) return null;
                    dto.setRecruitingProjects(rs.getInt("recruiting"));
                    dto.setAwaitingClosure(rs.getInt("closing"));
                    dto.setSuccessfulProjects(rs.getInt("funding_success"));
                    dto.setFailedProjects(rs.getInt("funding_failed"));
                    dto.setSettlementReviewProjects(rs.getInt("settle_review"));
                    dto.setPaidCancelRequests(rs.getInt("paid_cancel"));
                    dto.setPendingProjects(rs.getInt("pending_projects"));
                    dto.setEditRequests(rs.getInt("edit_requests"));
                    dto.setCancelRequests(rs.getInt("cancel_requests"));
                    dto.setAffectedEditRequests(rs.getInt("affected_edit"));
                    dto.setAffectedCancelRequests(rs.getInt("affected_cancel"));
                    dto.setUnresolvedEditRequests(rs.getInt("unresolved_edit"));
                    dto.setUnresolvedCancelRequests(rs.getInt("unresolved_cancel"));
                }
            }
            try (PreparedStatement ps = conn.prepareStatement(signalsSql); ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) return null;
                dto.setAnomalySignals(rs.getInt("anomaly_signals"));
                dto.setLowRatingSignals(rs.getInt("low_rating_signals"));
                dto.setWaitingQnaCount(rs.getInt("waiting_qna"));
                dto.setViews(rs.getLong("views"));
            }
            try {
                dto.setProjectProgress(queryProjectProgress(conn, cutoff));
            } catch (SQLException e) {
                e.printStackTrace(); // 현재 상태 차트 실패만 분리한다.
            }
            conn.commit();
            return dto;
        } catch (Exception e) {
            e.printStackTrace();
            return null; // 집계 실패를 실제 0건과 구별한다.
        }
    }
}
