package wadiz.admin.dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import wadiz.admin.dto.AdminAnalyticsDTO;
import wadiz.common.DBManager;

/** 분석 화면 전용 읽기 집계. 목록의 LIMIT 및 화면 필터에 영향을 받지 않는다. */
public class AdminAnalyticsDAO {
    private static final String KOREA_NOW = "DATE_ADD(UTC_TIMESTAMP(), INTERVAL 9 HOUR)";

    public AdminAnalyticsDTO getOverview() {
        AdminAnalyticsDTO dto = new AdminAnalyticsDTO();
        // FundingService의 유효 신청 상태와 1차 정상 결제 기준(구 주문 NULL 호환)을 유지한다.
        String valid = "COALESCE(o.payment_status, 'SUCCESS') IN ('PENDING', 'SUCCESS', 'PROCESSING', 'UNKNOWN')";
        String ordersSql = "SELECT COALESCE(SUM(CASE WHEN " + valid + " THEN o.amount ELSE 0 END), 0) AS application_amt, "
                + "SUM(CASE WHEN " + valid + " THEN 1 ELSE 0 END) AS application_cnt, "
                + "SUM(CASE WHEN p.funding_state = 'SUCCESS' AND o.payment_status = 'PENDING' THEN 1 ELSE 0 END) AS bill_pending, "
                + "SUM(CASE WHEN o.payment_status = 'PROCESSING' THEN 1 ELSE 0 END) AS bill_processing, "
                + "SUM(CASE WHEN o.payment_status = 'UNKNOWN' THEN 1 ELSE 0 END) AS bill_unknown, "
                + "SUM(CASE WHEN o.payment_status = 'FAIL' THEN 1 ELSE 0 END) AS bill_failed "
                + "FROM wadiz_orders o LEFT JOIN wadiz_product p ON p.id = o.product_id";

        // 마감 판정과 실제 결제가 끝난 후 READY인 프로젝트만 정산 검토 대상으로 집계한다.
        String projectSql = "SELECT "
                + "SUM(CASE WHEN COALESCE(m.status, 'APPROVED') = 'APPROVED' AND p.funding_state = 'OPEN' "
                + "AND p.funding_end_at > " + KOREA_NOW + " THEN 1 ELSE 0 END) AS recruiting, "
                + "SUM(CASE WHEN COALESCE(m.status, 'APPROVED') = 'APPROVED' AND p.funding_state = 'OPEN' "
                + "AND p.funding_end_at <= " + KOREA_NOW + " THEN 1 ELSE 0 END) AS closing, "
                + "SUM(CASE WHEN p.funding_state = 'SUCCESS' THEN 1 ELSE 0 END) AS funding_success, "
                + "SUM(CASE WHEN p.funding_state = 'FAILED' THEN 1 ELSE 0 END) AS funding_failed, "
                + "SUM(CASE WHEN COALESCE(m.status, 'APPROVED') = 'APPROVED' AND p.funding_state = 'SUCCESS' "
                + "AND COALESCE(m.settle_status, 'READY') = 'READY' AND COALESCE(o.paid_cnt, 0) > 0 "
                + "AND COALESCE(o.unresolved_cnt, 0) = 0 THEN 1 ELSE 0 END) AS settle_review, "
                + "SUM(CASE WHEN m.status = 'CANCEL_REQ' AND COALESCE(o.paid_cnt, 0) > 0 THEN 1 ELSE 0 END) AS paid_cancel "
                + "FROM wadiz_product p LEFT JOIN wadiz_project_meta m ON m.product_id = p.id "
                + "LEFT JOIN (SELECT product_id, "
                + "SUM(CASE WHEN COALESCE(payment_status, 'SUCCESS') = 'SUCCESS' THEN 1 ELSE 0 END) AS paid_cnt, "
                + "SUM(CASE WHEN payment_status IN ('PENDING','PROCESSING','UNKNOWN') THEN 1 ELSE 0 END) AS unresolved_cnt "
                + "FROM wadiz_orders GROUP BY product_id) o ON o.product_id = p.id";

        // 기존 FDS/저평점 규칙에 걸린 누적 참고 신호(처리 여부 컬럼이 없으므로 미처리 건수가 아니다).
        String signalsSql = "SELECT "
                + "(SELECT COUNT(*) FROM wadiz_orders o "
                + "LEFT JOIN (SELECT user_id, COUNT(*) AS u_cnt FROM wadiz_orders GROUP BY user_id) uc ON o.user_id = uc.user_id "
                + "WHERE o.amount >= 500000 OR COALESCE(uc.u_cnt, 0) >= 3 OR o.payment_status IN ('REFUNDED','CANCELLED')) AS anomaly_signals, "
                + "(SELECT COUNT(*) FROM wadiz_comment WHERE COALESCE(rating, 5) <= 2) AS low_rating_signals, "
                + "(SELECT COUNT(*) FROM wadiz_qna WHERE status = 'WAITING') AS waiting_qna";

        try (Connection conn = DBManager.getConnection()) {
            try (PreparedStatement ps = conn.prepareStatement(ordersSql); ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) return null;
                dto.setApplicationAmount(rs.getLong("application_amt"));
                dto.setApplicationOrders(rs.getInt("application_cnt"));
                dto.setBillingPending(rs.getInt("bill_pending"));
                dto.setBillingProcessing(rs.getInt("bill_processing"));
                dto.setBillingUnknown(rs.getInt("bill_unknown"));
                dto.setBillingFailed(rs.getInt("bill_failed"));
            }
            try (PreparedStatement ps = conn.prepareStatement(projectSql); ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) return null;
                dto.setRecruitingProjects(rs.getInt("recruiting"));
                dto.setAwaitingClosure(rs.getInt("closing"));
                dto.setSuccessfulProjects(rs.getInt("funding_success"));
                dto.setFailedProjects(rs.getInt("funding_failed"));
                dto.setSettlementReviewProjects(rs.getInt("settle_review"));
                dto.setPaidCancelRequests(rs.getInt("paid_cancel"));
            }
            try (PreparedStatement ps = conn.prepareStatement(signalsSql); ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) return null;
                dto.setAnomalySignals(rs.getInt("anomaly_signals"));
                dto.setLowRatingSignals(rs.getInt("low_rating_signals"));
                dto.setWaitingQnaCount(rs.getInt("waiting_qna"));
            }
            return dto;
        } catch (Exception e) {
            e.printStackTrace();
            return null; // 집계 실패를 실제 0건과 구별한다.
        }
    }
}
