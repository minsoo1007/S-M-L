package wadiz.admin.dao;

import java.sql.*;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.*;
import wadiz.admin.dto.AdminStatDTO;
import wadiz.common.DBManager;
import wadiz.mail.MailService;
import wadiz.product.dto.ProductDTO;

public class AdminDAO {
    public static final int WITHDRAWN_PAGE_SIZE = 20;
    private static final String WITHDRAWN_STATUS = "WITHDRAWN";

    // =========================================================================
    // [기존 메서드 호환 유지 영역]
    // =========================================================================

    // 1. 관리자 프로젝트 심사 목록 조회
	public List<ProductDTO> getAdminProjects(String statusFilter) {
        List<ProductDTO> list = new ArrayList<ProductDTO>();
        StringBuilder sql = new StringBuilder(
            "SELECT p.*, COALESCE(m.status, 'APPROVED') AS status, COALESCE(m.target_amount, 1000000) AS target_amount "
          + "FROM wadiz_product p LEFT JOIN wadiz_project_meta m ON p.id = m.product_id WHERE 1=1 "
        );
        boolean bindParam = false;
        if ("CHANGE_REQ".equals(statusFilter)) {
            sql.append(" AND COALESCE(m.status, 'APPROVED') IN ('EDIT_REQ', 'CANCEL_REQ') ");
        } else if ("PENDING".equals(statusFilter)) {
            // 등록 신청 전체 (대기 + 등록승인 + 등록반려 / 수정·취소 건 제외)
            sql.append(" AND COALESCE(m.status, 'APPROVED') IN ('PENDING', 'APPROVED', 'REJECTED') "
                     + " AND COALESCE(m.reject_reason, '') NOT LIKE '[수정반려]%' "
                     + " AND COALESCE(m.reject_reason, '') NOT LIKE '[취소반려]%' "
                     + " AND COALESCE((SELECT h.action_type FROM wadiz_project_history h WHERE h.product_id = p.id ORDER BY h.history_id DESC LIMIT 1), '') NOT IN ('EDIT_REJECTED', 'CANCEL_REJECTED') ");
        } else if ("EDIT_REQ".equals(statusFilter)) {
            // 수정 신청 전체 (수정대기 + 수정승인 + 수정반려)
            sql.append(" AND (COALESCE(m.status, 'APPROVED') IN ('EDIT_REQ', 'EDIT_ALLOWED') "
                     + " OR COALESCE(m.reject_reason, '') LIKE '[수정반려]%' "
                     + " OR COALESCE((SELECT h.action_type FROM wadiz_project_history h WHERE h.product_id = p.id ORDER BY h.history_id DESC LIMIT 1), '') = 'EDIT_REJECTED') ");
        } else if ("CANCEL_REQ".equals(statusFilter)) {
            // 취소 신청 전체 (취소대기 + 취소승인 + 취소반려)
            sql.append(" AND (COALESCE(m.status, 'APPROVED') IN ('CANCEL_REQ', 'CANCELED') "
                     + " OR COALESCE(m.reject_reason, '') LIKE '[취소반려]%' "
                     + " OR COALESCE((SELECT h.action_type FROM wadiz_project_history h WHERE h.product_id = p.id ORDER BY h.history_id DESC LIMIT 1), '') = 'CANCEL_REJECTED') ");
        } else if ("APPROVED".equals(statusFilter)) {
            sql.append(" AND COALESCE(m.status, 'APPROVED') IN ('APPROVED', 'EDIT_ALLOWED', 'CANCELED') "
                     + " AND COALESCE(m.reject_reason, '') NOT LIKE '[수정반려]%' "
                     + " AND COALESCE(m.reject_reason, '') NOT LIKE '[취소반려]%' "
                     + " AND COALESCE((SELECT h.action_type FROM wadiz_project_history h WHERE h.product_id = p.id ORDER BY h.history_id DESC LIMIT 1), '') NOT IN ('EDIT_REJECTED', 'CANCEL_REJECTED') ");
        } else if ("REJECTED".equals(statusFilter)) {
            sql.append(" AND (COALESCE(m.status, 'APPROVED') = 'REJECTED' "
                     + " OR COALESCE(m.reject_reason, '') LIKE '[수정반려]%' "
                     + " OR COALESCE(m.reject_reason, '') LIKE '[취소반려]%' "
                     + " OR COALESCE((SELECT h.action_type FROM wadiz_project_history h WHERE h.product_id = p.id ORDER BY h.history_id DESC LIMIT 1), '') IN ('EDIT_REJECTED', 'CANCEL_REJECTED')) ");
        } else if (statusFilter != null && !"ALL".equals(statusFilter)) {
            sql.append(" AND COALESCE(m.status, 'APPROVED') = ? ");
            bindParam = true;
        }
        sql.append(" ORDER BY COALESCE(m.updated_at, m.created_at) DESC, p.id DESC");

        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement pstmt = conn.prepareStatement(sql.toString())) {
                if (bindParam) {
                    pstmt.setString(1, statusFilter);
                }
                try (ResultSet rs = pstmt.executeQuery()) {
                    while (rs.next()) {
                        list.add(DBManager.mapRow(rs));
                    }
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    // 기존 호환용 상태 변경
    public void updateProjectStatus(int productId, String status) {
        updateProjectStatusWithReason(productId, status, "", "admin");
    }

    // 기존 호환용 프로젝트 삭제
    public void deleteProject(int productId) {
        deleteProject(productId, "admin");
    }

    // 상세 페이지 조회 로그 적재 (Detail.wa 호출)
    public void logProductView(String userId, String userName, int productId) {
        String sql = "INSERT INTO wadiz_view_log (user_id, user_name, product_id) VALUES (?, ?, ?)";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminLogColumns(conn);
            try (PreparedStatement pstmt = conn.prepareStatement(sql)) {
                pstmt.setString(1, (userId != null && !userId.isEmpty()) ? userId : "guest");
                pstmt.setString(2, (userName != null && !userName.isEmpty()) ? userName : "비회원(방문자)");
                pstmt.setInt(3, productId);
                pstmt.executeUpdate();
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // 각 프로젝트별 등록 일시(created_at) 맵 조회
    public Map<Integer, String> getProjectCreatedDates() {
        Map<Integer, String> map = new HashMap<Integer, String>();
        String sql = "SELECT product_id, DATE_FORMAT(COALESCE(created_at, NOW()), '%Y-%m-%d %H:%i') AS reg_dt FROM wadiz_project_meta";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminLogColumns(conn);
            try (PreparedStatement pstmt = conn.prepareStatement(sql);
                 ResultSet rs = pstmt.executeQuery()) {
                while (rs.next()) {
                    map.put(rs.getInt("product_id"), rs.getString("reg_dt"));
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return map;
    }

    // 전체 펀딩 구매·결제 로그 조회 (4-1 실시간 결제 스트림, 4-2 환불 내역, 4-3 배송지 조회)
    // 인덱스: [0]orderId, [1]userId, [2]userName, [3]productId, [4]title, [5]rewardName, [6]qty, [7]amount, [8]payMethod, [9]payStatus, [10]fundedAt, [11]address
    public List<String[]> getAllOrderLogs() {
        return getAllOrderLogs(false);
    }

    public List<String[]> getFinanceOrderLogs() {
        return getAllOrderLogs(true);
    }

    private List<String[]> getAllOrderLogs(boolean includeDelivery) {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT o.order_id, o.user_id, COALESCE(u.name, o.receiver_name, o.user_id) AS u_name, "
                   + "o.product_id, p.title, o.reward_name, COALESCE(o.quantity, 1) AS qty, o.amount, "
                   + "COALESCE(o.payment_method, 'CARD') AS pay_method, COALESCE(o.payment_status, 'SUCCESS') AS pay_status, "
                   + "DATE_FORMAT(o.funded_at, '%Y-%m-%d %H:%i:%s') AS f_date, COALESCE(o.address, '-') AS addr "
                   + (includeDelivery ? ", o.receiver_name, o.receiver_phone, d.carrier_code, d.tracking_number " : "")
                   + "FROM wadiz_orders o "
                   + "LEFT JOIN wadiz_product p ON o.product_id = p.id "
                   + "LEFT JOIN wadiz_user u ON o.user_id = u.user_id "
                   + (includeDelivery ? "LEFT JOIN wadiz_delivery d ON d.order_id=o.order_id " : "")
                   + "ORDER BY o.order_id DESC LIMIT 200";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql);
             ResultSet rs = pstmt.executeQuery()) {
            while (rs.next()) {
                String[] row = new String[includeDelivery ? 16 : 12];
                row[0] = String.valueOf(rs.getInt("order_id"));
                row[1] = rs.getString("user_id");
                row[2] = rs.getString("u_name");
                row[3] = String.valueOf(rs.getInt("product_id"));
                row[4] = rs.getString("title") != null ? rs.getString("title") : "삭제된 프로젝트";
                row[5] = rs.getString("reward_name");
                row[6] = String.valueOf(rs.getInt("qty"));
                row[7] = String.valueOf(rs.getLong("amount"));
                row[8] = rs.getString("pay_method");
                row[9] = rs.getString("pay_status");
                row[10] = rs.getString("f_date");
                row[11] = rs.getString("addr");
                if (includeDelivery) {
                    row[12] = rs.getString("receiver_name");
                    row[13] = rs.getString("receiver_phone");
                    row[14] = rs.getString("carrier_code");
                    row[15] = rs.getString("tracking_number");
                }
                list.add(row);
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    // 전체 상품 구경(상세페이지 조회) 실시간 로그 (8-1 상품 조회 로그)
    // 인덱스: [0]logId, [1]userId, [2]userName, [3]productId, [4]title, [5]category, [6]maker, [7]viewedAt
    public List<String[]> getAllViewLogs() {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT v.log_id, v.user_id, v.user_name, v.product_id, p.title, p.category, p.maker, "
                   + "DATE_FORMAT(v.viewed_at, '%Y-%m-%d %H:%i:%s') AS v_date "
                   + "FROM wadiz_view_log v "
                   + "JOIN wadiz_product p ON v.product_id = p.id "
                   + "ORDER BY v.log_id DESC LIMIT 200";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminLogColumns(conn);
            try (PreparedStatement pstmt = conn.prepareStatement(sql);
                 ResultSet rs = pstmt.executeQuery()) {
                while (rs.next()) {
                    String[] row = new String[8];
                    row[0] = String.valueOf(rs.getInt("log_id"));
                    row[1] = rs.getString("user_id");
                    row[2] = rs.getString("user_name");
                    row[3] = String.valueOf(rs.getInt("product_id"));
                    row[4] = rs.getString("title");
                    row[5] = rs.getString("category");
                    row[6] = rs.getString("maker");
                    row[7] = rs.getString("v_date");
                    list.add(row);
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    // 전체 리뷰/댓글 통합 조회 (6-2 리뷰 관리)
    // 인덱스: [0]commentId, [1]productId, [2]title, [3]userId, [4]userName, [5]rating, [6]content, [7]createdAt
    public List<String[]> getAllCommentLogs() {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT c.comment_id, c.product_id, p.title, c.user_id, c.user_name, COALESCE(c.rating, 5) AS rating, "
                   + "c.content, DATE_FORMAT(c.created_at, '%Y-%m-%d %H:%i:%s') AS c_date "
                   + "FROM wadiz_comment c "
                   + "LEFT JOIN wadiz_product p ON c.product_id = p.id "
                   + "ORDER BY c.comment_id DESC LIMIT 200";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureRatingColumn(conn);
            try (PreparedStatement pstmt = conn.prepareStatement(sql);
                 ResultSet rs = pstmt.executeQuery()) {
                while (rs.next()) {
                    String[] row = new String[8];
                    row[0] = String.valueOf(rs.getInt("comment_id"));
                    row[1] = String.valueOf(rs.getInt("product_id"));
                    row[2] = rs.getString("title") != null ? rs.getString("title") : "삭제된 프로젝트";
                    row[3] = rs.getString("user_id");
                    row[4] = rs.getString("user_name");
                    row[5] = String.valueOf(rs.getInt("rating"));
                    row[6] = rs.getString("content");
                    row[7] = rs.getString("c_date");
                    list.add(row);
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }


    // =========================================================================
    // [1. 대시보드 및 통계] (1-1 종합 브리핑 / 1-2 3분할 차트 / 1-3 카테고리·결제수단 / 1-4 전환율)
    // =========================================================================

    // 1-1. 실시간 종합 브리핑 KPI 집계 (수수료 20% / 메이커 정산 80%)
    public AdminStatDTO getAdminStatSummary() {
        AdminStatDTO dto = new AdminStatDTO();
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);

         // 프로젝트 상태별 집계 (수정신청 · 취소신청 포함)
            String pSql = "SELECT COUNT(*) AS total, "
                        + "SUM(CASE WHEN COALESCE(m.status, 'APPROVED') = 'PENDING' THEN 1 ELSE 0 END) AS pending_cnt, "
                        + "SUM(CASE WHEN COALESCE(m.status, 'APPROVED') = 'APPROVED' THEN 1 ELSE 0 END) AS approved_cnt, "
                        + "SUM(CASE WHEN COALESCE(m.status, 'APPROVED') = 'REJECTED' THEN 1 ELSE 0 END) AS rejected_cnt, "
                        + "SUM(CASE WHEN COALESCE(m.status, 'APPROVED') = 'EDIT_REQ' THEN 1 ELSE 0 END) AS edit_req_cnt, "
                        + "SUM(CASE WHEN COALESCE(m.status, 'APPROVED') = 'CANCEL_REQ' THEN 1 ELSE 0 END) AS cancel_req_cnt, "
                        + "SUM(CASE WHEN COALESCE(m.status, 'APPROVED') = 'APPROVED' AND p.remaining_day <= 0 THEN 1 ELSE 0 END) AS closed_cnt "
                        + "FROM wadiz_product p LEFT JOIN wadiz_project_meta m ON p.id = m.product_id";
            try (PreparedStatement ps = conn.prepareStatement(pSql); ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    dto.setTotalProjects(rs.getInt("total"));
                    dto.setPendingProjects(rs.getInt("pending_cnt"));
                    dto.setApprovedProjects(rs.getInt("approved_cnt"));
                    dto.setRejectedProjects(rs.getInt("rejected_cnt"));
                    dto.setEditReqProjects(rs.getInt("edit_req_cnt"));
                    dto.setCancelReqProjects(rs.getInt("cancel_req_cnt"));
                    dto.setClosedProjects(rs.getInt("closed_cnt"));
                }
            }

            // 주문 · 매출 · 환불 집계
            String oSql = "SELECT COUNT(*) AS total_orders, "
                        + "SUM(CASE WHEN COALESCE(payment_status, 'SUCCESS') = 'SUCCESS' THEN 1 ELSE 0 END) AS success_cnt, "
                        + "COALESCE(SUM(CASE WHEN COALESCE(payment_status, 'SUCCESS') = 'SUCCESS' THEN amount ELSE 0 END), 0) AS gmv, "
                        + "COALESCE(SUM(CASE WHEN payment_status = 'REFUNDED' THEN amount ELSE 0 END), 0) AS refund_amt, "
                        + "SUM(CASE WHEN payment_status = 'REFUNDED' THEN 1 ELSE 0 END) AS refund_cnt, "
                        + "SUM(CASE WHEN payment_status IN ('CANCELED', 'CANCELLED') THEN 1 ELSE 0 END) AS cancel_cnt "
                        + "FROM wadiz_orders";
            try (PreparedStatement ps = conn.prepareStatement(oSql); ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    int totalOrders = rs.getInt("total_orders");
                    long gmv = rs.getLong("gmv");
                    long fee = Math.round(gmv * 0.20);
                    long makerAmt = gmv - fee;

                    dto.setTotalOrders(totalOrders);
                    dto.setSuccessfulOrders(rs.getInt("success_cnt"));
                    dto.setCanceledOrders(rs.getInt("cancel_cnt"));
                    dto.setTotalGmv(gmv);
                    dto.setPlatformFee(fee);
                    dto.setMakerSettlement(makerAmt);
                    dto.setRefundedAmount(rs.getLong("refund_amt"));
                    dto.setRefundCount(rs.getInt("refund_cnt"));
                }
            }

            // 회원 / 조회수 / 미답변 Q&A / 리뷰 수
            dto.setTotalMembers(querySingleInt(conn, "SELECT COUNT(*) FROM wadiz_user"));
            int views = querySingleInt(conn, "SELECT COUNT(*) FROM wadiz_view_log");
            dto.setTotalViews(views);
            dto.setWaitingQnaCount(querySingleInt(conn, "SELECT COUNT(*) FROM wadiz_qna WHERE status = 'WAITING'"));
            dto.setTotalComments(querySingleInt(conn, "SELECT COUNT(*) FROM wadiz_comment"));

            if (views > 0) {
                double rate = ((double) dto.getSuccessfulOrders() / views) * 100.0;
                dto.setConversionRate(Math.round(rate * 100.0) / 100.0);
            } else {
                dto.setConversionRate(0.0);
            }
            dto.setSummaryAvailable(true);
        } catch (Exception e) {
            e.printStackTrace();
        }
        return dto;
    }

    // 1-2A. 펀딩 라이프사이클 3단계 통계 (1단계: 심사대기, 2단계: 펀딩 진행중, 3단계: 마감/제작·정산)
    public Map<String, Integer> getLifecycleStats() {
        Map<String, Integer> map = new LinkedHashMap<String, Integer>();
        map.put("STAGE1_PENDING", 0);
        map.put("STAGE2_ACTIVE", 0);
        map.put("STAGE3_CLOSED", 0);
        map.put("REJECTED", 0);

        String sql = "SELECT "
                   + "SUM(CASE WHEN COALESCE(m.status, 'APPROVED') = 'PENDING' THEN 1 ELSE 0 END) AS s1, "
                   + "SUM(CASE WHEN COALESCE(m.status, 'APPROVED') = 'APPROVED' AND p.remaining_day > 0 THEN 1 ELSE 0 END) AS s2, "
                   + "SUM(CASE WHEN COALESCE(m.status, 'APPROVED') = 'APPROVED' AND p.remaining_day <= 0 THEN 1 ELSE 0 END) AS s3, "
                   + "SUM(CASE WHEN COALESCE(m.status, 'APPROVED') = 'REJECTED' THEN 1 ELSE 0 END) AS rej "
                   + "FROM wadiz_product p LEFT JOIN wadiz_project_meta m ON p.id = m.product_id";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            if (rs.next()) {
                map.put("STAGE1_PENDING", rs.getInt("s1"));
                map.put("STAGE2_ACTIVE", rs.getInt("s2"));
                map.put("STAGE3_CLOSED", rs.getInt("s3"));
                map.put("REJECTED", rs.getInt("rej"));
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return map;
    }

    // 1-2B. 오늘 포함 최근 14일 결제완료 추이 (한국 날짜 기준, 구 주문은 신청 시각 대체)
    // 인덱스: [0]date(YYYY-MM-DD), [1]orderCount, [2]totalAmount, [3]platformFee(20%)
    public List<String[]> getDailyOrderTrend() {
        List<String[]> list = new ArrayList<String[]>();
        LocalDate today = LocalDate.now(ZoneId.of("Asia/Seoul"));
        LocalDate start = today.minusDays(13);
        Map<String, String[]> byDate = new LinkedHashMap<String, String[]>();
        String sql = "SELECT DATE_FORMAT(COALESCE(paid_at, funded_at), '%Y-%m-%d') AS dt, COUNT(*) AS cnt, "
                   + "COALESCE(SUM(amount), 0) AS amt "
                   + "FROM wadiz_orders "
                   + "WHERE COALESCE(payment_status, 'SUCCESS') = 'SUCCESS' "
                   + "AND COALESCE(paid_at, funded_at) >= ? AND COALESCE(paid_at, funded_at) < ? "
                   + "GROUP BY DATE_FORMAT(COALESCE(paid_at, funded_at), '%Y-%m-%d') "
                   + "ORDER BY dt";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, start.toString());
            ps.setString(2, today.plusDays(1).toString());
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    long amt = rs.getLong("amt");
                    byDate.put(rs.getString("dt"), new String[] {
                        rs.getString("dt"),
                        String.valueOf(rs.getInt("cnt")),
                        String.valueOf(amt),
                        String.valueOf(Math.round(amt * 0.20))
                    });
                }
            }
            // 주문이 없는 날짜도 0으로 표시해 연속된 14일을 유지한다.
            for (LocalDate date = start; !date.isAfter(today); date = date.plusDays(1)) {
                String day = date.toString();
                list.add(byDate.getOrDefault(day, new String[] { day, "0", "0", "0" }));
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    // 1-3A. 카테고리별 프로젝트 수 · 총 펀딩액 · 평균 달성률 (7-3 카테고리 편성에서도 재사용)
    // 인덱스: [0]category, [1]projectCount, [2]totalAmount, [3]avgRate, [4]supporters, [5]paidAmount
    public List<String[]> getCategoryStats() {
        List<String[]> result = getCategoryStatsForAnalysis();
        return result == null ? new ArrayList<String[]>() : result;
    }

    // 기존 호출자는 빈 목록을 유지하고 분석 화면만 실패와 빈 결과를 구분한다.
    public List<String[]> getCategoryStatsForAnalysis() {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT COALESCE(p.category, '기타') AS cat, COUNT(*) AS cnt, "
                   + "COALESCE(SUM(p.total_amount), 0) AS sum_amt, "
                   + "ROUND(COALESCE(AVG(p.achievement_rate), 0), 1) AS avg_rate, "
                   + "COALESCE(SUM(p.supporters), 0) AS sum_sup, "
                   + "COALESCE(SUM(o.paid_amt), 0) AS paid_amt "
                   + "FROM wadiz_product p LEFT JOIN (SELECT product_id, SUM(amount) AS paid_amt FROM wadiz_orders "
                   + "WHERE COALESCE(payment_status, 'SUCCESS') = 'SUCCESS' GROUP BY product_id) o ON p.id = o.product_id "
                   + "GROUP BY COALESCE(p.category, '기타') ORDER BY sum_amt DESC";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                list.add(new String[] {
                    rs.getString("cat"),
                    String.valueOf(rs.getInt("cnt")),
                    String.valueOf(rs.getLong("sum_amt")),
                    String.valueOf(rs.getDouble("avg_rate")),
                    String.valueOf(rs.getInt("sum_sup")),
                    String.valueOf(rs.getLong("paid_amt"))
                });
            }
        } catch (Exception e) {
            e.printStackTrace();
            return null;
        }
        return list;
    }

    // 1-3B. 결제수단별 분석 (도넛/파이 차트용)
    // 인덱스: [0]payMethod, [1]orderCount, [2]totalAmount
    public List<String[]> getPaymentMethodStats() {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT COALESCE(payment_method, 'CARD') AS pm, COUNT(*) AS cnt, "
                   + "COALESCE(SUM(amount), 0) AS sum_amt "
                   + "FROM wadiz_orders WHERE COALESCE(payment_status, 'SUCCESS') = 'SUCCESS' "
                   + "GROUP BY COALESCE(payment_method, 'CARD') ORDER BY sum_amt DESC";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                list.add(new String[] {
                    rs.getString("pm"),
                    String.valueOf(rs.getInt("cnt")),
                    String.valueOf(rs.getLong("sum_amt"))
                });
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    // 1-4. 프로젝트별 조회 전환율 리포트 (상위 20개)
    // 인덱스: [0]productId, [1]title, [2]category, [3]viewCount, [4]orderCount, [5]conversionRate(%), [6]orderAmount
    public List<String[]> getConversionReport() {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT p.id, p.title, p.category, "
                   + "COALESCE(v.v_cnt, 0) AS views, "
                   + "COALESCE(o.o_cnt, 0) AS orders, "
                   + "COALESCE(o.o_amt, 0) AS o_amt "
                   + "FROM wadiz_product p "
                   + "LEFT JOIN (SELECT product_id, COUNT(*) AS v_cnt FROM wadiz_view_log GROUP BY product_id) v ON p.id = v.product_id "
                   + "LEFT JOIN (SELECT product_id, COUNT(*) AS o_cnt, SUM(amount) AS o_amt FROM wadiz_orders WHERE COALESCE(payment_status, 'SUCCESS') = 'SUCCESS' GROUP BY product_id) o ON p.id = o.product_id "
                   + "WHERE COALESCE(v.v_cnt, 0) > 0 OR COALESCE(o.o_cnt, 0) > 0 "
                   + "ORDER BY orders DESC, views DESC LIMIT 20";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminLogColumns(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql); ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    int views = rs.getInt("views");
                    int orders = rs.getInt("orders");
                    double cvr = views > 0 ? Math.round(((double) orders / views) * 10000.0) / 100.0 : 0.0;
                    list.add(new String[] {
                        String.valueOf(rs.getInt("id")),
                        rs.getString("title"),
                        rs.getString("category"),
                        String.valueOf(views),
                        String.valueOf(orders),
                        String.valueOf(cvr),
                        String.valueOf(rs.getLong("o_amt"))
                    });
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }


    // =========================================================================
    // [2. 프로젝트 심사] (2-1 신규심사 / 2-2 진행중 / 2-3 마감·제작공정 / 2-4 반려이력)
    // =========================================================================

    // 프로젝트별 메타 상세 정보 맵 (반려사유, 제작공정 STEP1~STEP4, 정산상태, 정산일시, 등록일시)
    // value 배열: [0]rejectReason, [1]prodStep, [2]settleStatus, [3]settledAt, [4]createdAt
    public Map<Integer, String[]> getProjectMetaMap() {
        Map<Integer, String[]> map = new HashMap<Integer, String[]>();
        String sql = "SELECT product_id, COALESCE(reject_reason, '') AS r_reason, "
                   + "COALESCE(prod_step, 'STEP1') AS p_step, "
                   + "COALESCE(settle_status, 'READY') AS s_status, "
                   + "COALESCE(DATE_FORMAT(settled_at, '%Y-%m-%d %H:%i'), '-') AS s_at, "
                   + "COALESCE(DATE_FORMAT(created_at, '%Y-%m-%d %H:%i'), '-') AS c_at "
                   + "FROM wadiz_project_meta";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql); ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    map.put(rs.getInt("product_id"), new String[] {
                        rs.getString("r_reason"),
                        rs.getString("p_step"),
                        rs.getString("s_status"),
                        rs.getString("s_at"),
                        rs.getString("c_at")
                    });
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return map;
    }

    // 2-1 & 2-4. 프로젝트 승인/반려 + 반려 사유 저장 + 감사 로그 기록
    public void updateProjectStatusWithReason(int productId, String status, String rejectReason, String adminId) {
        String reason = (rejectReason != null) ? rejectReason.trim() : "";
        String sql = "INSERT INTO wadiz_project_meta (product_id, maker_id, status, reject_reason) VALUES (?, 'admin', ?, ?) "
                   + "ON DUPLICATE KEY UPDATE status = ?, reject_reason = ?";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement pstmt = conn.prepareStatement(sql)) {
                pstmt.setInt(1, productId);
                pstmt.setString(2, status);
                pstmt.setString(3, reason);
                pstmt.setString(4, status);
                pstmt.setString(5, reason);
                pstmt.executeUpdate();
            }
            writeAuditLog(conn, adminId, "PROJECT_" + status, "PROJECT", String.valueOf(productId),
                "상태 변경 -> " + status + (reason.isEmpty() ? "" : " (사유: " + reason + ")"));
            if ("APPROVED".equalsIgnoreCase(status)) {
                sendProjectAlert(conn, "MAKER_" + productId, "[프로젝트 승인] #" + productId,
                    "신청하신 프로젝트가 심사 승인되어 스토어에 공개되었습니다.", adminId);
            } else if ("REJECTED".equalsIgnoreCase(status)) {
                sendProjectAlert(conn, "MAKER_" + productId, "[프로젝트 반려] #" + productId,
                    "프로젝트 심사가 반려되었습니다." + (reason.isEmpty() ? "" : " 사유: " + reason), adminId);
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // 2-3. 마감 프로젝트 리워드 제작 공정 단계 변경 (STEP1:결제확정 ~ STEP4:배송완료)
    public void updateProjectStep(int productId, String prodStep, String adminId) {
        String sql = "INSERT INTO wadiz_project_meta (product_id, maker_id, status, prod_step) VALUES (?, 'admin', 'APPROVED', ?) "
                   + "ON DUPLICATE KEY UPDATE prod_step = ?";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement pstmt = conn.prepareStatement(sql)) {
                pstmt.setInt(1, productId);
                pstmt.setString(2, prodStep);
                pstmt.setString(3, prodStep);
                pstmt.executeUpdate();
            }
            writeAuditLog(conn, adminId, "STEP_CHANGE", "PROJECT", String.valueOf(productId), "제작 공정 변경 -> " + prodStep);
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // 프로젝트 영구 삭제 + 감사 로그 기록
    public void deleteProject(int productId, String adminId) {
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement p1 = conn.prepareStatement("DELETE FROM wadiz_product WHERE id = ?")) {
                p1.setInt(1, productId);
                p1.executeUpdate();
            }
            try (PreparedStatement p2 = conn.prepareStatement("DELETE FROM wadiz_project_meta WHERE product_id = ?")) {
                p2.setInt(1, productId);
                p2.executeUpdate();
            }
            writeAuditLog(conn, adminId, "PROJECT_DELETE", "PROJECT", String.valueOf(productId), "프로젝트 영구 삭제");
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

 // 2-5A. 판매자 수정 신청 승인 -> 수정 권한 부여(EDIT_ALLOWED) + 기존 결제/예약 일괄 환불 + 알림 발송
    public int approveEditRequest(int productId, String adminId) {
        int refundedOrders = 0;
        String sql = "UPDATE wadiz_project_meta SET status = 'EDIT_ALLOWED', reject_reason = '', updated_at = NOW() WHERE product_id = ?";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);

            refundedOrders = refundAndCancelAllOrders(conn, productId);

            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, productId);
                ps.executeUpdate();
            }

            sendProjectAlert(conn, "MAKER_" + productId, "[수정 권한 승인] 프로젝트 #" + productId,
                "관리자가 수정 신청을 승인했습니다. 마이페이지에서 금액 및 내용을 수정하실 수 있습니다.", adminId);
            if (refundedOrders > 0) {
                sendProjectAlert(conn, "BUYER_" + productId, "[결제 예약 취소 안내] 프로젝트 #" + productId,
                    "메이커의 프로젝트 수정 승인으로 기존 결제/예약 " + refundedOrders + "건이 자동 환불·취소되었습니다.", adminId);
            }

            String note = "관리자 수정 권한 승인 완료 (기존 결제/예약 환불 " + refundedOrders + "건 · 알림 발송)";
            recordProjectHistory(conn, productId, "EDIT_ALLOWED", adminId, note);
            writeAuditLog(conn, adminId, "EDIT_ALLOWED", "PROJECT", String.valueOf(productId), note);
        } catch (Exception e) {
            e.printStackTrace();
        }
        return refundedOrders;
    }

    // 2-5A-2. 판매자 수정 신청 반려 -> 기존 승인 상태(APPROVED) 유지 + 판매자 알림 발송
    public void rejectEditRequest(int productId, String reason, String adminId) {
    	String rawMsg = (reason != null && !reason.trim().isEmpty()) ? reason.trim() : "수정 요청 내용이 운영 기준에 맞지 않아 반려되었습니다.";
        String msg = rawMsg.startsWith("[수정반려]") ? rawMsg : "[수정반려] " + rawMsg;
        String sql = "UPDATE wadiz_project_meta SET status = 'APPROVED', reject_reason = ?, updated_at = NOW() WHERE product_id = ?";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setString(1, msg);
                ps.setInt(2, productId);
                ps.executeUpdate();
            }
            sendProjectAlert(conn, "MAKER_" + productId, "[수정 신청 반려] 프로젝트 #" + productId,
                "수정 신청이 반려되어 기존 프로젝트 상태가 유지됩니다. 사유: " + msg, adminId);
            recordProjectHistory(conn, productId, "EDIT_REJECTED", adminId, "수정 신청 반려: " + msg);
            writeAuditLog(conn, adminId, "EDIT_REJECT", "PROJECT", String.valueOf(productId), "판매자 수정 신청 반려 (사유: " + msg + ")");
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // 2-5B. 판매자 취소 신청 승인 -> 소프트 삭제(CANCELED) + 기존 결제/예약 일괄 환불 + 알림 발송
    public int approveCancelRequest(int productId, String adminId) {
        int refundedOrders = 0;
        try (Connection conn = DBManager.getConnection()) {
            conn.setAutoCommit(false);
            try {
            try (PreparedStatement guard = conn.prepareStatement("SELECT status FROM wadiz_project_meta WHERE product_id=? FOR UPDATE")) {
                guard.setInt(1, productId);
                try (ResultSet row = guard.executeQuery()) {
                    if (!row.next() || !"CANCEL_REQ".equals(row.getString(1))) { conn.rollback(); return 0; }
                }
            }

            try (PreparedStatement lock = conn.prepareStatement("SELECT payment_status FROM wadiz_orders WHERE product_id=? FOR UPDATE")) {
                lock.setInt(1, productId);
                try (ResultSet rows = lock.executeQuery()) {
                    while (rows.next()) {
                        String status = rows.getString(1);
                        if ("PROCESSING".equals(status) || "UNKNOWN".equals(status))
                            throw new SQLException("처리 중인 결제 결과를 확인한 후 취소하세요.");
                    }
                }
            }
            try (PreparedStatement close = conn.prepareStatement(
                    "UPDATE wadiz_refund_request r JOIN wadiz_orders o ON o.order_id=r.order_id "
                    +"SET r.status='CANCELED',r.handled_at=NOW(),r.handled_by=? WHERE o.product_id=? "
                    +"AND o.payment_status='SUCCESS' AND r.status IN ('PENDING','APPROVED') AND r.refunded_at IS NULL")) {
                close.setString(1,adminId); close.setInt(2,productId); close.executeUpdate();
            }
            try (PreparedStatement add = conn.prepareStatement(
                    "INSERT INTO wadiz_refund_request(order_id,refund_type,reason,status,handled_by,handled_at,refund_amount) "
                    +"SELECT order_id,'PROJECT_CANCEL','프로젝트 취소','APPROVED',?,NOW(),amount FROM wadiz_orders "
                    +"WHERE product_id=? AND payment_status='SUCCESS'")) {
                add.setString(1,adminId); add.setInt(2,productId); refundedOrders=add.executeUpdate();
            }
            try (PreparedStatement cancel = conn.prepareStatement(
                    "UPDATE wadiz_orders SET payment_status='CANCELED' WHERE product_id=? AND payment_status IN ('PENDING','READY','SCHEDULED')")) {
                cancel.setInt(1,productId); cancel.executeUpdate();
            }

            try (PreparedStatement p1 = conn.prepareStatement("UPDATE wadiz_product SET remaining_day = 0 WHERE id = ?")) {
                p1.setInt(1, productId);
                p1.executeUpdate();
            }
            try (PreparedStatement p2 = conn.prepareStatement(
                    "INSERT INTO wadiz_project_meta (product_id, maker_id, status, reject_reason, updated_at) "
                  + "VALUES (?, 'admin', 'CANCELED', '판매자 취소 신청 관리자 승인', NOW()) "
                  + "ON DUPLICATE KEY UPDATE status = 'CANCELED', reject_reason = '판매자 취소 신청 관리자 승인', updated_at = NOW()")) {
                p2.setInt(1, productId);
                p2.executeUpdate();
            }

            sendProjectAlert(conn, "MAKER_" + productId, "[취소 신청 승인] 프로젝트 #" + productId,
                "프로젝트 취소 신청이 승인되어 스토어에서 비노출 처리되었습니다.", adminId);
            if (refundedOrders > 0) {
                sendProjectAlert(conn, "BUYER_" + productId, "[프로젝트 취소 및 환불 안내] 프로젝트 #" + productId,
                    "프로젝트 취소 승인으로 기존 결제/예약 " + refundedOrders + "건이 전액 환불 승인되었습니다.", adminId);
            }

            String note = "관리자 취소 승인 (소프트 삭제 · 기록 보존, 결제/예약 환불 " + refundedOrders + "건 · 알림 발송)";
            recordProjectHistory(conn, productId, "CANCEL_APPROVED", adminId, note);
            writeAuditLog(conn, adminId, "CANCEL_APPROVE", "PROJECT", String.valueOf(productId), note);
            conn.commit();
            } catch (Exception e) { conn.rollback(); throw e; }
        } catch (Exception e) {
            throw new IllegalStateException("프로젝트 취소 승인 실패", e);
        }
        return refundedOrders;
    }

    // 2-5C. 판매자 취소 신청 반려 -> 기존 승인 상태(APPROVED) 유지 + 판매자 알림 발송
    public void rejectCancelRequest(int productId, String reason, String adminId) {
    	String rawMsg = (reason != null && !reason.trim().isEmpty()) ? reason.trim() : "관리자 검토 결과 취소 신청이 거절되어 기존 펀딩이 유지됩니다.";
        String msg = rawMsg.startsWith("[취소반려]") ? rawMsg : "[취소반려] " + rawMsg;
        String sql = "UPDATE wadiz_project_meta SET status = 'APPROVED', reject_reason = ?, updated_at = NOW() WHERE product_id = ?";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setString(1, msg);
                ps.setInt(2, productId);
                ps.executeUpdate();
            }
            sendProjectAlert(conn, "MAKER_" + productId, "[취소 신청 반려] 프로젝트 #" + productId,
                "취소 신청이 반려되어 기존 펀딩이 유지됩니다. 사유: " + msg, adminId);
            recordProjectHistory(conn, productId, "CANCEL_REJECTED", adminId, "취소 신청 반려: " + msg);
            writeAuditLog(conn, adminId, "CANCEL_REJECT", "PROJECT", String.valueOf(productId), "판매자 취소 신청 반려 (사유: " + msg + ")");
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // [공용 헬퍼] 일반 결제(SUCCESS) + 예약 결제(SCHEDULED) 일괄 환불·취소
    private int refundAndCancelAllOrders(Connection conn, int productId) {
        int count = 0;
        try (PreparedStatement ps = conn.prepareStatement(
                "UPDATE wadiz_orders SET payment_status = 'REFUNDED' "
              + "WHERE product_id = ? AND COALESCE(payment_status, 'SUCCESS') IN ('SUCCESS', 'SCHEDULED', 'READY', 'PENDING')")) {
            ps.setInt(1, productId);
            count += ps.executeUpdate();
        } catch (Exception ignored) {}

        try (PreparedStatement ps2 = conn.prepareStatement(
                "UPDATE wadiz_orders SET schedule_status = 'CANCELED', payment_status = 'REFUNDED' "
              + "WHERE product_id = ? AND schedule_status = 'SCHEDULED'")) {
            ps2.setInt(1, productId);
            ps2.executeUpdate();
        } catch (Exception ignored) {}
        return count;
    }

    // [공용 헬퍼] 판매자/구매자 알림 기록
    private void sendProjectAlert(Connection conn, String targetGroup, String title, String message, String adminId) {
        String sql = "INSERT INTO wadiz_admin_push (target_group, title, message, sent_by) VALUES (?, ?, ?, ?)";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, targetGroup);
            ps.setString(2, title);
            ps.setString(3, message);
            ps.setString(4, (adminId != null && !adminId.isEmpty()) ? adminId : "admin");
            ps.executeUpdate();
        } catch (Exception ignored) {}
    }

    // =========================================================================
    // [3. 정산 관리] (3-1 수수료 20% 장부 / 3-2 정산 승인 80% / 3-3 명세서 / 3-4 미달성 일괄 환불)
    // =========================================================================

    // 3-1, 3-2, 3-3, 3-4 통합 정산 원장 조회
    // 인덱스: [0]id, [1]title, [2]maker, [3]targetAmount, [4]fundedAmount, [5]achievementRate,
    //        [6]platformFee(20%), [7]makerPayout(80%), [8]remainingDay, [9]prodStep, [10]settleStatus, [11]settledAt, [12]orderCount
    public List<String[]> getSettlementProjects() {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT p.id, p.title, p.maker, COALESCE(m.target_amount, 1000000) AS target_amt, "
                   + "COALESCE(o.real_amt, p.total_amount) AS funded_amt, p.achievement_rate, p.remaining_day, "
                   + "COALESCE(m.prod_step, 'STEP1') AS prod_step, "
                   + "COALESCE(m.settle_status, 'READY') AS settle_status, "
                   + "COALESCE(DATE_FORMAT(m.settled_at, '%Y-%m-%d %H:%i'), '-') AS settled_at, "
                   + "COALESCE(o.o_cnt, 0) AS o_cnt "
                   + "FROM wadiz_product p "
                   + "LEFT JOIN wadiz_project_meta m ON p.id = m.product_id "
                   + "LEFT JOIN (SELECT product_id, COUNT(*) AS o_cnt, SUM(amount) AS real_amt "
                   + "           FROM wadiz_orders WHERE COALESCE(payment_status, 'SUCCESS') = 'SUCCESS' GROUP BY product_id) o ON p.id = o.product_id "
                   + "WHERE COALESCE(m.status, 'APPROVED') = 'APPROVED' "
                   + "ORDER BY FIELD(COALESCE(m.settle_status, 'READY'), 'READY', 'SETTLED', 'REFUNDED'), funded_amt DESC LIMIT 200";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql); ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    long funded = rs.getLong("funded_amt");
                    long fee = Math.round(funded * 0.20);
                    long payout = funded - fee;
                    list.add(new String[] {
                        String.valueOf(rs.getInt("id")),
                        rs.getString("title"),
                        rs.getString("maker"),
                        String.valueOf(rs.getLong("target_amt")),
                        String.valueOf(funded),
                        String.valueOf(rs.getInt("achievement_rate")),
                        String.valueOf(fee),
                        String.valueOf(payout),
                        String.valueOf(rs.getInt("remaining_day")),
                        rs.getString("prod_step"),
                        rs.getString("settle_status"),
                        rs.getString("settled_at"),
                        String.valueOf(rs.getInt("o_cnt"))
                    });
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    // 3-2. 메이커 80% 정산 승인
    public void approveSettlement(int productId, String adminId) {
        String sql = "INSERT INTO wadiz_project_meta (product_id, maker_id, status, settle_status, settled_at) "
                   + "VALUES (?, 'admin', 'APPROVED', 'SETTLED', NOW()) "
                   + "ON DUPLICATE KEY UPDATE settle_status = 'SETTLED', settled_at = NOW()";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            boolean notifySettlement = MailService.settlementPending(conn,productId);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, productId);
                ps.executeUpdate();
            }
            if(notifySettlement) MailService.settlementComplete(productId);
            writeAuditLog(conn, adminId, "SETTLE_APPROVE", "PROJECT", String.valueOf(productId), "메이커 80% 정산 승인 완료");
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // 3-4. 목표 미달성 프로젝트 일괄 환불 처리 (해당 프로젝트 성공 주문 전체 REFUNDED 전환)
    public int bulkRefundUnfundedProject(int productId, String adminId) {
        int refundedCount = 0;
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement ps1 = conn.prepareStatement(
                    "UPDATE wadiz_orders SET payment_status = 'REFUNDED' WHERE product_id = ? AND COALESCE(payment_status, 'SUCCESS') = 'SUCCESS'")) {
                ps1.setInt(1, productId);
                refundedCount = ps1.executeUpdate();
            }
            try (PreparedStatement ps2 = conn.prepareStatement(
                    "INSERT INTO wadiz_project_meta (product_id, maker_id, status, settle_status, settled_at) "
                  + "VALUES (?, 'admin', 'APPROVED', 'REFUNDED', NOW()) "
                  + "ON DUPLICATE KEY UPDATE settle_status = 'REFUNDED', settled_at = NOW()")) {
                ps2.setInt(1, productId);
                ps2.executeUpdate();
                recalculateProjectTotals(conn, productId);
            }
            writeAuditLog(conn, adminId, "BULK_REFUND", "PROJECT", String.valueOf(productId),
                "미달성 프로젝트 일괄 환불 처리 (환불 건수: " + refundedCount + "건)");
        } catch (Exception e) {
            e.printStackTrace();
        }
        return refundedCount;
    }


    // =========================================================================
    // [4. 주문 및 결제 관제] (4-2 개별 환불 처리 / 4-4 이상 거래 모니터링)
    // =========================================================================

 // 4-2. 주문 개별 결제 상태 변경 (기존 호출 호환)
    public void updateOrderPaymentStatus(int orderId, String newStatus, String adminId) {
        updateOrderPaymentStatus(orderId, newStatus, "", adminId);
    }

 // 4-2. 주문 개별 결제 상태 변경 + 이상 거래(FDS) 환불/복구 이력 및 모금액 동기화
    public void updateOrderPaymentStatus(int orderId, String newStatus, String reason, String adminId) {
        String safeReason = (reason != null && !reason.trim().isEmpty())
                ? reason.trim()
                : "[이상 거래 감지 직권 환불] 관리자 FDS 검토에 따른 직권 취소";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            conn.setAutoCommit(false);
            try {
                int productId = 0;
                try (PreparedStatement psFind = conn.prepareStatement(
                        "SELECT product_id FROM wadiz_orders WHERE order_id = ? FOR UPDATE")) {
                    psFind.setInt(1, orderId);
                    try (ResultSet rs = psFind.executeQuery()) {
                        if (rs.next()) productId = rs.getInt("product_id");
                    }
                }

                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE wadiz_orders SET payment_status = ? WHERE order_id = ?")) {
                    ps.setString(1, newStatus);
                    ps.setInt(2, orderId);
                    ps.executeUpdate();
                }

                if ("REFUNDED".equalsIgnoreCase(newStatus)) {
                    try (PreparedStatement psClose = conn.prepareStatement(
                            "UPDATE wadiz_refund_request SET status = 'CANCELED', handled_by = ?, handled_at = NOW() "
                          + "WHERE order_id = ? AND status IN ('PENDING', 'APPROVED') AND refunded_at IS NULL")) {
                        psClose.setString(1, adminId);
                        psClose.setInt(2, orderId);
                        psClose.executeUpdate();
                    }
                    try (PreparedStatement psIns = conn.prepareStatement(
                            "INSERT INTO wadiz_refund_request "
                          + "(order_id, refund_type, reason, status, handled_by, handled_at, refund_amount, refunded_at) "
                          + "SELECT order_id, 'ADMIN_ANOMALY', ?, 'REFUNDED', ?, NOW(), amount, NOW() "
                          + "FROM wadiz_orders WHERE order_id = ?")) {
                        psIns.setString(1, safeReason);
                        psIns.setString(2, adminId);
                        psIns.setInt(3, orderId);
                        psIns.executeUpdate();
                    }
                } else if ("SUCCESS".equalsIgnoreCase(newStatus)) {
                    // FDS 취소 후 재승인(복구) 시 관리자 직권 환불 기록 원복
                    try (PreparedStatement psRestore = conn.prepareStatement(
                            "UPDATE wadiz_refund_request "
                          + "SET status = 'CANCELED', refunded_at = NULL, handled_by = ?, handled_at = NOW() "
                          + "WHERE order_id = ? AND refund_type = 'ADMIN_ANOMALY' AND status = 'REFUNDED'")) {
                        psRestore.setString(1, adminId);
                        psRestore.setInt(2, orderId);
                        psRestore.executeUpdate();
                    }
                }

                if (productId > 0) {
                    recalculateProjectTotals(conn, productId);
                }

                String detailLog = "주문 결제 상태 변경 -> " + newStatus
                        + (reason != null && !reason.trim().isEmpty() ? " (사유: " + reason.trim() + ")" : "");
                writeAuditLog(conn, adminId, "ORDER_" + newStatus, "ORDER", String.valueOf(orderId), detailLog);
                conn.commit();
            } catch (Exception e) {
                conn.rollback();
                throw e;
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // [공용 헬퍼] 주문 변동 후 프로젝트 모금액 · 서포터 수 · 달성률 재계산
    private void recalculateProjectTotals(Connection conn, int productId) throws SQLException {
        String sumSql = "UPDATE wadiz_product p SET "
                      + "p.total_amount = (SELECT COALESCE(SUM(amount), 0) FROM wadiz_orders "
                      + "                  WHERE product_id = ? AND payment_status IN ('PENDING', 'SUCCESS', 'PROCESSING', 'UNKNOWN')), "
                      + "p.supporters = (SELECT COUNT(*) FROM wadiz_orders "
                      + "                WHERE product_id = ? AND payment_status IN ('PENDING', 'SUCCESS', 'PROCESSING', 'UNKNOWN')) "
                      + "WHERE p.id = ?";
        try (PreparedStatement ps = conn.prepareStatement(sumSql)) {
            ps.setInt(1, productId);
            ps.setInt(2, productId);
            ps.setInt(3, productId);
            ps.executeUpdate();
        }

        String rateSql = "UPDATE wadiz_product p "
                       + "LEFT JOIN wadiz_project_meta m ON m.product_id = p.id "
                       + "SET p.achievement_rate = CASE "
                       + "    WHEN COALESCE(m.target_amount, 0) <= 0 THEN 0 "
                       + "    ELSE LEAST(2147483647, FLOOR(COALESCE(p.total_amount, 0) * 100.0 / m.target_amount)) END "
                       + "WHERE p.id = ?";
        try (PreparedStatement ps = conn.prepareStatement(rateSql)) {
            ps.setInt(1, productId);
            ps.executeUpdate();
        }
    }

    // 4-4. 이상 거래(FDS) 탐지 (단건 50만원 이상 고액 결제 또는 동일 유저 3건 이상 다빈도 결제)
    // 인덱스: [0]orderId, [1]userId, [2]userName, [3]title, [4]amount, [5]payStatus, [6]fundedAt, [7]riskTag
    public List<String[]> getAnomalyOrders() {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT o.order_id, o.user_id, COALESCE(u.name, o.receiver_name, o.user_id) AS u_name, "
                   + "COALESCE(p.title, '삭제된 프로젝트') AS title, o.amount, "
                   + "COALESCE(o.payment_status, 'SUCCESS') AS pay_status, "
                   + "DATE_FORMAT(o.funded_at, '%Y-%m-%d %H:%i:%s') AS f_date, "
                   + "uc.u_cnt "
                   + "FROM wadiz_orders o "
                   + "LEFT JOIN wadiz_product p ON o.product_id = p.id "
                   + "LEFT JOIN wadiz_user u ON o.user_id = u.user_id "
                   + "LEFT JOIN (SELECT user_id, COUNT(*) AS u_cnt FROM wadiz_orders GROUP BY user_id) uc ON o.user_id = uc.user_id "
                   + "WHERE o.amount >= 500000 OR COALESCE(uc.u_cnt, 0) >= 3 OR o.payment_status IN ('REFUNDED', 'CANCELED', 'CANCELLED') "
                   + "ORDER BY o.funded_at DESC, o.order_id DESC LIMIT 100";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                long amt = rs.getLong("amount");
                int uCnt = rs.getInt("u_cnt");
                String pStatus = rs.getString("pay_status");
                StringBuilder tag = new StringBuilder();
                if (amt >= 500000) tag.append("고액결제 ");
                if (uCnt >= 3) tag.append("다빈도(").append(uCnt).append("건) ");
                if ("REFUNDED".equals(pStatus) || "CANCELLED".equals(pStatus)) tag.append("취소/환불 ");

                list.add(new String[] {
                    String.valueOf(rs.getInt("order_id")),
                    rs.getString("user_id"),
                    rs.getString("u_name"),
                    rs.getString("title"),
                    String.valueOf(amt),
                    pStatus,
                    rs.getString("f_date"),
                    tag.toString().trim()
                });
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }


    // =========================================================================
    // [5. 회원 및 메이커 CRM] (5-1 서포터 / 5-2 메이커 / 5-3 쿠폰·포인트 / 5-4 악성 유저 제재)
    // =========================================================================

    // 5-1, 5-3, 5-4. 전체 서포터(회원) 목록 + 누적 주문건수/결제액 + 포인트/쿠폰 + 계정상태
    // 인덱스: [0]userId, [1]name, [2]role, [3]userStatus, [4]point, [5]couponCount, [6]orderCount, [7]totalSpent, [8]createdAt
    public List<String[]> getAllMembers() {
        return getMembers(true);
    }

    public List<String[]> getManagedMembers() {
        return getMembers(false);
    }

    private List<String[]> getMembers(boolean includeWithdrawn) {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT u.user_id, COALESCE(u.name, u.user_id) AS u_name, "
                   + "COALESCE(u.role, 'USER') AS role, "
                   + "COALESCE(u.user_status, 'ACTIVE') AS u_status, "
                   + "COALESCE(u.point, 0) AS pt, COALESCE(u.coupon_count, 0) AS cp, "
                   + "COALESCE(o.o_cnt, 0) AS o_cnt, COALESCE(o.o_sum, 0) AS o_sum, "
                   + "COALESCE(DATE_FORMAT(u.created_at, '%Y-%m-%d'), '-') AS join_dt "
                   + "FROM wadiz_user u "
                   + "LEFT JOIN (SELECT user_id, COUNT(*) AS o_cnt, SUM(amount) AS o_sum FROM wadiz_orders WHERE COALESCE(payment_status, 'SUCCESS') = 'SUCCESS' GROUP BY user_id) o "
                   + "ON u.user_id = o.user_id "
                   + (includeWithdrawn ? "" : "WHERE COALESCE(u.user_status, 'ACTIVE') <> '" + WITHDRAWN_STATUS + "' ")
                   + "ORDER BY o_sum DESC, u.user_id ASC LIMIT 200";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql); ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(new String[] {
                        rs.getString("user_id"),
                        rs.getString("u_name"),
                        rs.getString("role"),
                        rs.getString("u_status"),
                        String.valueOf(rs.getInt("pt")),
                        String.valueOf(rs.getInt("cp")),
                        String.valueOf(rs.getInt("o_cnt")),
                        String.valueOf(rs.getLong("o_sum")),
                        rs.getString("join_dt")
                    });
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    public List<String[]> getWithdrawnMembers(String keyword, int page) throws Exception {
        List<String[]> members = new ArrayList<>();
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);

            // Older databases can store the account status without a withdrawal date.
            boolean hasWithdrawnAt;
            try (ResultSet columns = conn.getMetaData().getColumns(conn.getCatalog(), null, "wadiz\\_user", "withdrawn\\_at")) {
                hasWithdrawnAt = columns.next();
            }
            String withdrawnDate = hasWithdrawnAt ? "DATE_FORMAT(withdrawn_at, '%Y-%m-%d')" : "NULL";
            String dateOrder = hasWithdrawnAt ? "withdrawn_at DESC, " : "";
            String sql = "SELECT user_id, name, COALESCE(role, 'USER'), " + withdrawnDate
                    + " FROM wadiz_user WHERE user_status = ?"
                    + " AND (user_id LIKE ? ESCAPE '!' OR name LIKE ? ESCAPE '!')"
                    + " ORDER BY " + dateOrder + "user_id ASC LIMIT ? OFFSET ?";
            String pattern = "%" + keyword.replace("!", "!!").replace("%", "!%").replace("_", "!_") + "%";
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setString(1, WITHDRAWN_STATUS);
                ps.setString(2, pattern);
                ps.setString(3, pattern);
                ps.setInt(4, WITHDRAWN_PAGE_SIZE + 1);
                ps.setLong(5, (page - 1L) * WITHDRAWN_PAGE_SIZE);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        members.add(new String[] {rs.getString(1), rs.getString(2), rs.getString(3), rs.getString(4)});
                    }
                }
            }
        }
        return members;
    }

    // 5-2. 메이커별 성과 집계 (등록 프로젝트 수, 총 모금액, 평균 달성률, 총 서포터 수)
    // 인덱스: [0]makerName, [1]projectCount, [2]totalAmount, [3]avgAchievementRate, [4]totalSupporters
    public List<String[]> getMakerSummaryList() {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT COALESCE(maker, '미지정 메이커') AS mk, COUNT(*) AS p_cnt, "
                   + "COALESCE(SUM(total_amount), 0) AS sum_amt, "
                   + "ROUND(COALESCE(AVG(achievement_rate), 0), 1) AS avg_rate, "
                   + "COALESCE(SUM(supporters), 0) AS sum_sup "
                   + "FROM wadiz_product GROUP BY COALESCE(maker, '미지정 메이커') ORDER BY sum_amt DESC LIMIT 100";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                list.add(new String[] {
                    rs.getString("mk"),
                    String.valueOf(rs.getInt("p_cnt")),
                    String.valueOf(rs.getLong("sum_amt")),
                    String.valueOf(rs.getDouble("avg_rate")),
                    String.valueOf(rs.getInt("sum_sup"))
                });
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    // 5-3. 회원 포인트 / 쿠폰 지급
    public void grantUserBenefit(String userId, int addPoint, int addCoupon, String adminId) {
        String sql = "UPDATE wadiz_user SET point = COALESCE(point, 0) + ?, coupon_count = COALESCE(coupon_count, 0) + ? WHERE user_id = ?";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, addPoint);
                ps.setInt(2, addCoupon);
                ps.setString(3, userId);
                ps.executeUpdate();
            }
            writeAuditLog(conn, adminId, "BENEFIT_GRANT", "USER", userId,
                "포인트 +" + addPoint + "P / 쿠폰 +" + addCoupon + "장 지급");
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // 5-4. 악성 유저 제재 / 해제 (ACTIVE / SUSPENDED / BANNED)
    public boolean updateUserStatus(String userId, String userStatus, String adminId) {
        if (!"ACTIVE".equals(userStatus) && !"SUSPENDED".equals(userStatus) && !"BANNED".equals(userStatus)) {
            return false;
        }
        String sql = "UPDATE wadiz_user SET user_status = ? WHERE user_id = ? AND COALESCE(user_status, 'ACTIVE') <> ?";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setString(1, userStatus);
                ps.setString(2, userId);
                ps.setString(3, WITHDRAWN_STATUS);
                if (ps.executeUpdate() == 0) return false;
            }
            writeAuditLog(conn, adminId, "USER_" + userStatus, "USER", userId, "회원 계정 상태 변경 -> " + userStatus);
            return true;
        } catch (Exception e) {
            e.printStackTrace();
            return false;
        }
    }


    // =========================================================================
    // [6. CS 커뮤니티] (6-1 문의 모니터링 / 6-2 리뷰 삭제 / 6-3 공지·FAQ / 6-4 분쟁 조정)
    // =========================================================================

    // 6-1A. 전체 Q&A 문의 목록 조회
    // 인덱스: [0]qnaId, [1]category, [2]userId, [3]userName, [4]title, [5]content, [6]answer, [7]status, [8]createdAt
    public List<String[]> getAllQnaLogs() {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT qna_id, category, user_id, user_name, title, content, COALESCE(answer, '') AS ans, "
                   + "COALESCE(status, 'WAITING') AS st, DATE_FORMAT(created_at, '%Y-%m-%d %H:%i') AS c_dt "
                   + "FROM wadiz_qna WHERE title NOT LIKE '[프로젝트 신고%' ORDER BY FIELD(COALESCE(status, 'WAITING'), 'WAITING', 'ANSWERED'), qna_id DESC LIMIT 100";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureQnaTable(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql); ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(new String[] {
                        String.valueOf(rs.getInt("qna_id")),
                        rs.getString("category"),
                        rs.getString("user_id"),
                        rs.getString("user_name"),
                        rs.getString("title"),
                        rs.getString("content"),
                        rs.getString("ans"),
                        rs.getString("st"),
                        rs.getString("c_dt")
                    });
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    // 6-1B. 관리자 Q&A 답변 등록
    public void answerQna(int qnaId, String answer, String adminId) {
        String sql = "UPDATE wadiz_qna SET answer = ?, status = 'ANSWERED', answered_at = NOW() WHERE qna_id = ?";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setString(1, answer);
                ps.setInt(2, qnaId);
                ps.executeUpdate();
            }
            writeAuditLog(conn, adminId, "QNA_ANSWER", "CS", String.valueOf(qnaId), "1:1 문의 관리자 답변 등록");
        } catch (Exception e) {
            e.printStackTrace();
        }
    }
 // [신고 관리] 테이블 및 답변 컬럼 자동 보장
    private void ensureReportTable(Connection conn) {
        try (Statement st = conn.createStatement()) {
            st.executeUpdate(
                "CREATE TABLE IF NOT EXISTS wadiz_report ("
              + "report_id INT AUTO_INCREMENT PRIMARY KEY, "
              + "product_id INT DEFAULT 0, "
              + "user_id VARCHAR(100) NOT NULL, "
              + "user_name VARCHAR(100) DEFAULT '', "
              + "reason_type VARCHAR(100) DEFAULT '기타 신고', "
              + "content TEXT NOT NULL, "
              + "answer TEXT, "
              + "status VARCHAR(20) DEFAULT 'WAITING', "
              + "created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, "
              + "answered_at TIMESTAMP NULL)"
            );
        } catch (Exception ignored) {}
        try (Statement st = conn.createStatement()) {
            st.executeUpdate("ALTER TABLE wadiz_report ADD COLUMN answer TEXT");
        } catch (Exception ignored) {}
        try (Statement st = conn.createStatement()) {
            st.executeUpdate("ALTER TABLE wadiz_report ADD COLUMN status VARCHAR(20) DEFAULT 'WAITING'");
        } catch (Exception ignored) {}
        try (Statement st = conn.createStatement()) {
            st.executeUpdate("ALTER TABLE wadiz_report ADD COLUMN answered_at TIMESTAMP NULL");
        } catch (Exception ignored) {}
    }

 // [신고 관리] wadiz_qna에 '[프로젝트 신고%'로 접수된 신고 목록만 조회
    public List<String[]> getAllReports() {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT qna_id, category, user_id, user_name, title, content, COALESCE(answer, '') AS ans, "
                   + "COALESCE(status, 'WAITING') AS st, DATE_FORMAT(created_at, '%Y-%m-%d %H:%i') AS c_dt "
                   + "FROM wadiz_qna WHERE title LIKE '[프로젝트 신고%' "
                   + "ORDER BY FIELD(COALESCE(status, 'WAITING'), 'WAITING', 'ANSWERED'), qna_id DESC LIMIT 100";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureQnaTable(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql); ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(new String[] {
                        String.valueOf(rs.getInt("qna_id")),
                        rs.getString("category"),
                        rs.getString("user_id"),
                        rs.getString("user_name"),
                        rs.getString("title"),
                        rs.getString("content"),
                        rs.getString("ans"),
                        rs.getString("st"),
                        rs.getString("c_dt")
                    });
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    // [신고 관리] 관리자 신고 답변 등록
    public void answerReport(int reportId, String answer, String adminId) {
        String sql = "UPDATE wadiz_qna SET answer = ?, status = 'ANSWERED', answered_at = NOW() WHERE qna_id = ?";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setString(1, answer);
                ps.setInt(2, reportId);
                ps.executeUpdate();
            }
            writeAuditLog(conn, adminId, "REPORT_ANSWER", "CS", String.valueOf(reportId), "신고 접수 건 관리자 답변 등록");
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // 6-2. 부적절 리뷰(댓글) 삭제
    public void deleteComment(int commentId, String adminId) {
        String sql = "DELETE FROM wadiz_comment WHERE comment_id = ?";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, commentId);
                ps.executeUpdate();
            }
            writeAuditLog(conn, adminId, "COMMENT_DELETE", "CS", String.valueOf(commentId), "서포터 리뷰 삭제 조치");
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // 6-3A. 공지사항 / FAQ 목록 조회
    // 인덱스: [0]noticeId, [1]noticeType, [2]title, [3]content, [4]isPinned, [5]createdAt
    public List<String[]> getAllNotices() {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT notice_id, notice_type, title, content, is_pinned, "
                   + "DATE_FORMAT(created_at, '%Y-%m-%d %H:%i') AS c_dt "
                   + "FROM wadiz_notice ORDER BY is_pinned DESC, notice_id DESC LIMIT 100";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql); ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(new String[] {
                        String.valueOf(rs.getInt("notice_id")),
                        rs.getString("notice_type"),
                        rs.getString("title"),
                        rs.getString("content"),
                        String.valueOf(rs.getInt("is_pinned")),
                        rs.getString("c_dt")
                    });
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    // 6-3B. 공지/FAQ 등록
    public void addNotice(String noticeType, String title, String content, int isPinned, String adminId) {
        String sql = "INSERT INTO wadiz_notice (notice_type, title, content, is_pinned) VALUES (?, ?, ?, ?)";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setString(1, noticeType);
                ps.setString(2, title);
                ps.setString(3, content);
                ps.setInt(4, isPinned);
                ps.executeUpdate();
            }
            writeAuditLog(conn, adminId, "NOTICE_ADD", "CS", noticeType, "공지/FAQ 등록: " + title);
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // 6-3C. 공지/FAQ 삭제
    public void deleteNotice(int noticeId, String adminId) {
        String sql = "DELETE FROM wadiz_notice WHERE notice_id = ?";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, noticeId);
                ps.executeUpdate();
            }
            writeAuditLog(conn, adminId, "NOTICE_DELETE", "CS", String.valueOf(noticeId), "공지/FAQ 삭제");
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // 6-4. 분쟁 조정 센터 (저평점 1~2점 리뷰 + 결제/환불·배송 미답변 Q&A 통합 추출)
    // 인덱스: [0]caseType(LOW_RATING / QNA_DISPUTE), [1]refId, [2]userName, [3]targetTitle, [4]summary, [5]createdAt
    public List<String[]> getDisputeCases() {
        List<String[]> list = new ArrayList<String[]>();
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);

            // 저평점(1~2점) 리뷰
            String cSql = "SELECT c.comment_id, c.user_name, COALESCE(p.title, '삭제된 프로젝트') AS p_title, "
                        + "c.rating, c.content, DATE_FORMAT(c.created_at, '%Y-%m-%d %H:%i') AS dt "
                        + "FROM wadiz_comment c LEFT JOIN wadiz_product p ON c.product_id = p.id "
                        + "WHERE COALESCE(c.rating, 5) <= 2 ORDER BY c.comment_id DESC LIMIT 30";
            try (PreparedStatement ps = conn.prepareStatement(cSql); ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(new String[] {
                        "LOW_RATING",
                        String.valueOf(rs.getInt("comment_id")),
                        rs.getString("user_name"),
                        rs.getString("p_title"),
                        "[" + rs.getInt("rating") + "점] " + rs.getString("content"),
                        rs.getString("dt")
                    });
                }
            }

            // 결제/환불/배송 관련 미처리 문의
            String qSql = "SELECT qna_id, user_name, category, title, DATE_FORMAT(created_at, '%Y-%m-%d %H:%i') AS dt "
            		+ "FROM wadiz_qna WHERE status = 'WAITING' AND title NOT LIKE '[프로젝트 신고%' ORDER BY qna_id DESC LIMIT 30";
            try (PreparedStatement ps = conn.prepareStatement(qSql); ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(new String[] {
                        "QNA_DISPUTE",
                        String.valueOf(rs.getInt("qna_id")),
                        rs.getString("user_name"),
                        "[" + rs.getString("category") + "]",
                        rs.getString("title"),
                        rs.getString("dt")
                    });
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }


    // =========================================================================
    // [7. 스토어 전시] (7-1 히어로 배너 / 7-2 실시간 랭킹 / 7-3 카테고리 편성 / 7-4 알림 발송)
    // =========================================================================

    // 7-1A. 히어로 배너 목록 조회
    // 인덱스: [0]bannerId, [1]title, [2]subtitle, [3]imageUrl, [4]linkUrl, [5]displayOrder, [6]isActive
    public List<String[]> getAllBanners() {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT banner_id, title, subtitle, image_url, link_url, display_order, is_active "
                   + "FROM wadiz_banner ORDER BY display_order ASC, banner_id DESC";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql); ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(new String[] {
                        String.valueOf(rs.getInt("banner_id")),
                        rs.getString("title"),
                        rs.getString("subtitle"),
                        rs.getString("image_url"),
                        rs.getString("link_url"),
                        String.valueOf(rs.getInt("display_order")),
                        String.valueOf(rs.getInt("is_active"))
                    });
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    // 7-1B. 배너 추가
    public void addBanner(String title, String subtitle, String imageUrl, String linkUrl, int displayOrder, String adminId) {
        String sql = "INSERT INTO wadiz_banner (title, subtitle, image_url, link_url, display_order, is_active) VALUES (?, ?, ?, ?, ?, 1)";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setString(1, title);
                ps.setString(2, subtitle);
                ps.setString(3, imageUrl);
                ps.setString(4, linkUrl);
                ps.setInt(5, displayOrder);
                ps.executeUpdate();
            }
            writeAuditLog(conn, adminId, "BANNER_ADD", "BANNER", title, "히어로 배너 추가");
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // 7-1C. 배너 노출 토글
    public void toggleBannerStatus(int bannerId, int isActive, String adminId) {
        String sql = "UPDATE wadiz_banner SET is_active = ? WHERE banner_id = ?";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, isActive);
                ps.setInt(2, bannerId);
                ps.executeUpdate();
            }
            writeAuditLog(conn, adminId, "BANNER_TOGGLE", "BANNER", String.valueOf(bannerId), "배너 노출 상태 -> " + (isActive == 1 ? "ON" : "OFF"));
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // 7-1D. 배너 삭제
    public void deleteBanner(int bannerId, String adminId) {
        String sql = "DELETE FROM wadiz_banner WHERE banner_id = ?";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, bannerId);
                ps.executeUpdate();
            }
            writeAuditLog(conn, adminId, "BANNER_DELETE", "BANNER", String.valueOf(bannerId), "히어로 배너 삭제");
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // 7-2. 실시간 랭킹 TOP 20 (펀딩액 · 서포터 수 기준)
    public List<ProductDTO> getTopRankingProjects() {
        List<ProductDTO> list = new ArrayList<ProductDTO>();
        String sql = "SELECT p.*, COALESCE(m.status, 'APPROVED') AS status, COALESCE(m.target_amount, 1000000) AS target_amount "
                   + "FROM wadiz_product p LEFT JOIN wadiz_project_meta m ON p.id = m.product_id "
                   + "WHERE COALESCE(m.status, 'APPROVED') = 'APPROVED' "
                   + "ORDER BY p.total_amount DESC, p.supporters DESC LIMIT 20";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                list.add(DBManager.mapRow(rs));
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    // 7-3. 상품 전시 카테고리 변경
    public void updateProductCategory(int productId, String newCategory, String adminId) {
        String sql = "UPDATE wadiz_product SET category = ? WHERE id = ?";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setString(1, newCategory);
                ps.setInt(2, productId);
                ps.executeUpdate();
            }
            writeAuditLog(conn, adminId, "CATEGORY_UPDATE", "PROJECT", String.valueOf(productId), "전시 카테고리 변경 -> " + newCategory);
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // 7-4A. 관리자 전체/그룹 알림 발송 기록
    public void sendAdminPush(String targetGroup, String title, String message, String adminId) {
        String sql = "INSERT INTO wadiz_admin_push (target_group, title, message, sent_by) VALUES (?, ?, ?, ?)";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setString(1, targetGroup);
                ps.setString(2, title);
                ps.setString(3, message);
                ps.setString(4, (adminId != null && !adminId.isEmpty()) ? adminId : "admin");
                ps.executeUpdate();
            }
            writeAuditLog(conn, adminId, "PUSH_SEND", "SYSTEM", targetGroup, "알림 발송: " + title);
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // 7-4B. 알림 발송 이력 조회
    // 인덱스: [0]pushId, [1]targetGroup, [2]title, [3]message, [4]sentBy, [5]sentAt
    public List<String[]> getPushHistory() {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT push_id, target_group, title, message, sent_by, "
                   + "DATE_FORMAT(sent_at, '%Y-%m-%d %H:%i:%s') AS s_dt "
                   + "FROM wadiz_admin_push ORDER BY push_id DESC LIMIT 50";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql); ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(new String[] {
                        String.valueOf(rs.getInt("push_id")),
                        rs.getString("target_group"),
                        rs.getString("title"),
                        rs.getString("message"),
                        rs.getString("sent_by"),
                        rs.getString("s_dt")
                    });
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }
    
 // 2-5D. DB에 보존된 프로젝트 수정 · 취소 전체 변경 이력 조회 (최근 100건)
    // 인덱스: [0]historyId, [1]productId, [2]actionType, [3]actorId, [4]prevTitle, [5]newTitle,
    //        [6]prevTarget, [7]newTarget, [8]prevTotal, [9]newTotal, [10]prevRemDay, [11]newRemDay,
    //        [12]prevEndDate, [13]newEndDate, [14]note, [15]createdAt
    public List<String[]> getProjectChangeHistories() {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT history_id, product_id, action_type, COALESCE(actor_id, '-') AS actor_id, "
                   + "COALESCE(prev_title, '') AS pt, COALESCE(new_title, '') AS nt, "
                   + "COALESCE(prev_target_amount, 0) AS pta, COALESCE(new_target_amount, 0) AS nta, "
                   + "COALESCE(prev_total_amount, 0) AS ptot, COALESCE(new_total_amount, 0) AS ntot, "
                   + "COALESCE(prev_remaining_day, 0) AS prd, COALESCE(new_remaining_day, 0) AS nrd, "
                   + "COALESCE(prev_end_date, '-') AS ped, COALESCE(new_end_date, '-') AS ned, "
                   + "COALESCE(note, '') AS note, DATE_FORMAT(created_at, '%Y-%m-%d %H:%i:%s') AS c_dt "
                   + "FROM wadiz_project_history ORDER BY history_id DESC LIMIT 100";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql); ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(new String[] {
                        String.valueOf(rs.getInt("history_id")),
                        String.valueOf(rs.getInt("product_id")),
                        rs.getString("action_type"),
                        rs.getString("actor_id"),
                        rs.getString("pt"),
                        rs.getString("nt"),
                        String.valueOf(rs.getLong("pta")),
                        String.valueOf(rs.getLong("nta")),
                        String.valueOf(rs.getLong("ptot")),
                        String.valueOf(rs.getLong("ntot")),
                        String.valueOf(rs.getInt("prd")),
                        String.valueOf(rs.getInt("nrd")),
                        rs.getString("ped"),
                        rs.getString("ned"),
                        rs.getString("note"),
                        rs.getString("c_dt")
                    });
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }


    // =========================================================================
    // [8. 시스템 로그] (8-2 데이터 센터 / 8-3 작업 감사 로그 / 8-4 서버 진단)
    // =========================================================================

    // 8-2. 데이터 센터: 주요 테이블별 건수 집계 (CSV 백업 현황판용)
    public Map<String, Integer> getTableRowCounts() {
        Map<String, Integer> map = new LinkedHashMap<String, Integer>();
        String[] tables = {
            "wadiz_product", "wadiz_project_meta", "wadiz_orders",
            "wadiz_user", "wadiz_comment", "wadiz_qna",
            "wadiz_view_log", "wadiz_admin_audit_log", "wadiz_banner", "wadiz_notice"
        };
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            for (String tbl : tables) {
                map.put(tbl, querySingleInt(conn, "SELECT COUNT(*) FROM " + tbl));
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return map;
    }

    // 8-3A. 작업 감사 로그 조회
    // 인덱스: [0]auditId, [1]adminId, [2]actionType, [3]targetType, [4]targetId, [5]detail, [6]createdAt
    public List<String[]> getAuditLogs() {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT audit_id, admin_id, action_type, target_type, target_id, detail, "
                   + "DATE_FORMAT(created_at, '%Y-%m-%d %H:%i:%s') AS c_dt "
                   + "FROM wadiz_admin_audit_log ORDER BY audit_id DESC LIMIT 200";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql); ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(new String[] {
                        String.valueOf(rs.getInt("audit_id")),
                        rs.getString("admin_id"),
                        rs.getString("action_type"),
                        rs.getString("target_type"),
                        rs.getString("target_id"),
                        rs.getString("detail"),
                        rs.getString("c_dt")
                    });
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    // 8-3B. 감사 로그 적재 (외부 Action에서도 직접 호출 가능)
    public void recordAuditLog(String adminId, String actionType, String targetType, String targetId, String detail) {
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureAdminEnterpriseSchema(conn);
            writeAuditLog(conn, adminId, actionType, targetType, targetId, detail);
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // 8-4. 서버 및 DB 실시간 진단 정보
    public Map<String, String> getServerDiagnostics() {
        Map<String, String> diag = new LinkedHashMap<String, String>();
        Runtime rt = Runtime.getRuntime();
        long totalMem = rt.totalMemory() / (1024 * 1024);
        long freeMem = rt.freeMemory() / (1024 * 1024);
        long usedMem = totalMem - freeMem;
        long maxMem = rt.maxMemory() / (1024 * 1024);

        diag.put("javaVersion", System.getProperty("java.version"));
        diag.put("osName", System.getProperty("os.name") + " (" + System.getProperty("os.arch") + ")");
        diag.put("memoryUsed", usedMem + " MB / " + maxMem + " MB (할당: " + totalMem + " MB)");
        diag.put("cpuCores", String.valueOf(rt.availableProcessors()) + " Cores");

        long start = System.currentTimeMillis();
        try (Connection conn = DBManager.getConnection()) {
            DatabaseMetaData meta = conn.getMetaData();
            long ping = System.currentTimeMillis() - start;
            diag.put("dbStatus", "CONNECTED (" + ping + "ms)");
            diag.put("dbProduct", meta.getDatabaseProductName() + " " + meta.getDatabaseProductVersion());
            diag.put("dbUrl", meta.getURL());
        } catch (Exception e) {
            diag.put("dbStatus", "ERROR: " + e.getMessage());
            diag.put("dbProduct", "-");
            diag.put("dbUrl", "-");
        }
        return diag;
    }

    // =========================================================================
    // [내부 유틸리티]
    // =========================================================================

    private void writeAuditLog(Connection conn, String adminId, String actionType, String targetType, String targetId, String detail) {
        String sql = "INSERT INTO wadiz_admin_audit_log (admin_id, action_type, target_type, target_id, detail) VALUES (?, ?, ?, ?, ?)";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, (adminId != null && !adminId.isEmpty()) ? adminId : "admin");
            ps.setString(2, actionType);
            ps.setString(3, targetType);
            ps.setString(4, targetId);
            ps.setString(5, detail);
            ps.executeUpdate();
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    private int querySingleInt(Connection conn, String sql) {
        try (PreparedStatement ps = conn.prepareStatement(sql); ResultSet rs = ps.executeQuery()) {
            if (rs.next()) return rs.getInt(1);
        } catch (Exception ignored) {}
        return 0;
    }
    
    private void recordProjectHistory(Connection conn, int productId, String actionType, String actorId, String note) {
        String sel = "SELECT p.title, p.total_amount, p.remaining_day, COALESCE(m.target_amount, 1000000) AS target_amt, "
                   + "COALESCE(DATE_FORMAT(m.end_date, '%Y-%m-%d'), DATE_FORMAT(DATE_ADD(CURDATE(), INTERVAL GREATEST(p.remaining_day, 0) DAY), '%Y-%m-%d')) AS end_dt "
                   + "FROM wadiz_product p LEFT JOIN wadiz_project_meta m ON p.id = m.product_id WHERE p.id = ?";
        String ins = "INSERT INTO wadiz_project_history "
                   + "(product_id, action_type, actor_id, prev_title, new_title, "
                   + "prev_target_amount, new_target_amount, prev_total_amount, new_total_amount, "
                   + "prev_remaining_day, new_remaining_day, prev_end_date, new_end_date, note) "
                   + "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)";
        try (PreparedStatement ps = conn.prepareStatement(sel)) {
            ps.setInt(1, productId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    try (PreparedStatement pi = conn.prepareStatement(ins)) {
                        pi.setInt(1, productId);
                        pi.setString(2, actionType);
                        pi.setString(3, (actorId != null && !actorId.isEmpty()) ? actorId : "admin");
                        pi.setString(4, rs.getString("title"));
                        pi.setString(5, rs.getString("title"));
                        pi.setLong(6, rs.getLong("target_amt"));
                        pi.setLong(7, rs.getLong("target_amt"));
                        pi.setLong(8, rs.getLong("total_amount"));
                        pi.setLong(9, rs.getLong("total_amount"));
                        pi.setInt(10, rs.getInt("remaining_day"));
                        pi.setInt(11, rs.getInt("remaining_day"));
                        pi.setString(12, rs.getString("end_dt"));
                        pi.setString(13, rs.getString("end_dt"));
                        pi.setString(14, note);
                        pi.executeUpdate();
                    }
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }
}
