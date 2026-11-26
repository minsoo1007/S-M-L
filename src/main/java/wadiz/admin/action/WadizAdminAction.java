package wadiz.admin.action;

import java.io.PrintWriter;
import java.net.URLEncoder;
import java.sql.SQLException;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.util.*;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import com.google.gson.Gson;
import wadiz.admin.dao.AdminAutoPilotDAO;
import wadiz.admin.dao.AdminAnalyticsDAO;
import wadiz.admin.dao.AdminDAO;
import wadiz.admin.dao.AdminPurchaseDAO;
import wadiz.admin.dao.AdminSettlementListDAO;
import wadiz.admin.dto.AdminAnalyticsDTO;
import wadiz.admin.dto.AdminPeriodDTO;
import wadiz.admin.dto.AdminProjectPerformanceDTO;
import wadiz.admin.dto.AdminStatDTO;
import wadiz.admin.util.AdminAnalyticsCsv;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.product.dao.CommentDAO;
import wadiz.product.dto.ProductDTO;
import wadiz.order.payment.FundingWeb;

public class WadizAdminAction implements Action {
    @Override
    public ActionForward execute(HttpServletRequest request, HttpServletResponse response) throws Exception {
        request.setCharacterEncoding("UTF-8");
        
        String mode = request.getParameter("mode");
        HttpSession currentSession = request.getSession(false);
        String currentUser = FundingWeb.user(currentSession);
        boolean isAdmin = currentUser != null && ("admin".equalsIgnoreCase(currentUser)
                || "ADMIN".equalsIgnoreCase(String.valueOf(currentSession.getAttribute("role"))));
        if (!isAdmin) {
            boolean isApiOrExport = "aiAsk".equals(mode) || "aiExec".equals(mode) || "aiCsDraft".equals(mode)
                    || "purchaseProjects".equals(mode) || "purchaseOrders".equals(mode)
                    || "settlementProjects".equals(mode) || "exportCsv".equals(mode)
                    || "exportAnalyticsCsv".equals(mode);
            if (currentUser == null && !isApiOrExport) {
                ActionForward loginForward = new ActionForward();
                loginForward.setRedirect(true);
                loginForward.setPath("./Login.wa");
                return loginForward;
            }
            response.sendError(currentUser == null ? HttpServletResponse.SC_UNAUTHORIZED : HttpServletResponse.SC_FORBIDDEN);
            return null;
        }

        AdminDAO adminDao = new AdminDAO();
        AdminAutoPilotDAO autoDao = new AdminAutoPilotDAO();
        CommentDAO commentDao = new CommentDAO();
        Gson gson = new Gson();

        boolean canViewWithdrawn = currentUser != null && ("admin".equalsIgnoreCase(currentUser)
                || "ADMIN".equalsIgnoreCase(String.valueOf(currentSession.getAttribute("role"))));

        if ("purchaseProjects".equals(mode) || "purchaseOrders".equals(mode) || "settlementProjects".equals(mode)) {
            financeHistory(request, response, gson, mode);
            return null;
        }

        // [기존 호환] 댓글 삭제 모드 유지
        if ("deleteComment".equals(mode)) {
            int commentId = parseIntSafe(request.getParameter("comment_id"), 0);
            if (commentId > 0) {
                commentDao.deleteReview(commentId, "admin", true);
                adminDao.recordAuditLog(resolveAdminId(request), "COMMENT_DELETE", "CS", String.valueOf(commentId), "리뷰 삭제");
            }
            ActionForward delForward = new ActionForward();
            delForward.setRedirect(true);
            delForward.setPath("Admin.wa?tab=cs");
            return delForward;
        }

        // [AJAX 1] 비개발자용 AI 음성 · 자연어 비서 질문 응답 (JSON)
        if ("aiAsk".equals(mode)) {
            String question = request.getParameter("q");
            Map<String, Object> answerMap = autoDao.askAiAssistant(question);
            writeJson(response, gson.toJson(answerMap));
            return null;
        }

        // [AJAX 1-2] AI 에이전트 실제 DB 명령 실행 (JSON)
        if ("aiExec".equals(mode)) {
            String cmd = request.getParameter("cmd");
            Map<String, Object> execResult = autoDao.executeAgentCommand(cmd, resolveAdminId(request));
            writeJson(response, gson.toJson(execResult));
            return null;
        }

        // [AJAX 2] 1:1 문의 AI 답변 초안 즉시 생성 (JSON)
        if ("aiCsDraft".equals(mode)) {
            String category = request.getParameter("category");
            String title = request.getParameter("title");
            String content = request.getParameter("content");
            String draft = autoDao.generateCsAnswerDraft(category, title, content);

            Map<String, String> map = new HashMap<String, String>();
            map.put("draft", draft);
            writeJson(response, gson.toJson(map));
            return null;
        }

        // [다운로드] 8-2 데이터 센터: 원클릭 엑셀(CSV) 내보내기
        if ("exportCsv".equals(mode)) {
            String target = request.getParameter("target");
            if ("members".equals(target) && !canViewWithdrawn) {
                response.sendError(HttpServletResponse.SC_FORBIDDEN);
                return null;
            }
            exportCsv(response, adminDao, target != null ? target : "orders");
            return null;
        }

        // 분석 전용 다운로드: 기존 재무·시스템 백업과 별도로 처리한다.
        if ("exportAnalyticsCsv".equals(mode)) {
            exportAnalyticsCsv(request, response);
            return null;
        }

        // === [관리자 대시보드 8대 분류 · 32개 기능 + AI 자동화 데이터 통합 로드] ===
        String filter = request.getParameter("filter");
        if (filter == null || filter.isEmpty()) filter = "ALL";

        String activeTab = request.getParameter("tab");
        if (activeTab == null || activeTab.isEmpty()) activeTab = "dashboard";

        String activeSub = request.getParameter("sub");
        if (activeSub == null) activeSub = "";

        boolean withdrawnTab = "crm".equals(activeTab) && "crm-5".equals(activeSub);
        if (withdrawnTab && !canViewWithdrawn) {
            response.sendError(HttpServletResponse.SC_FORBIDDEN);
            return null;
        }

        // 1. 대시보드 & 통계
        AdminStatDTO stat = adminDao.getAdminStatSummary();
        AdminAnalyticsDAO analyticsDao = new AdminAnalyticsDAO();
        AdminAnalyticsDTO overview = analyticsDao.getOverview();
        // URL에서 선택한 기간을 세션에 보관해 다른 탭이나 업무 처리 후에도 유지한다.
        HttpSession periodSession = request.getSession();
        String selectedPeriod = request.getParameter("period");
        if (selectedPeriod == null) selectedPeriod = (String) periodSession.getAttribute("adminAnalyticsPeriod");
        AdminPeriodDTO.Range periodRange = AdminPeriodDTO.Range.fromCode(selectedPeriod);
        periodSession.setAttribute("adminAnalyticsPeriod", periodRange.getCode());
        AdminPeriodDTO periodStats = analyticsDao.getPeriodStats(periodRange);
        AdminProjectPerformanceDTO.Report projectReport = new AdminProjectPerformanceDTO.Report(
                periodStats == null ? null : periodStats.getProjectPerformance(),
                request.getParameter("analyticsKeyword"), request.getParameter("analyticsCategory"),
                request.getParameter("analyticsSort"), parseIntSafe(request.getParameter("analyticsPage"), 1));
        Map<String, Long> projectProgress = overview == null ? null : overview.getProjectProgress();
        Map<String, Integer> lifecycleStats = adminDao.getLifecycleStats();
        List<String[]> categoryStats = adminDao.getCategoryStatsForAnalysis();
        List<String[]> payMethodStats = adminDao.getPaymentMethodStats();
        List<String[]> projectHistories = adminDao.getProjectChangeHistories();

        // 2. 프로젝트 심사 + AI 적합도 자동 채점
        List<ProductDTO> adminList = adminDao.getAdminProjects(filter);
        List<ProductDTO> allProjects = "ALL".equals(filter) ? adminList : adminDao.getAdminProjects("ALL");
        Map<Integer, String> createdDates = adminDao.getProjectCreatedDates();
        Map<Integer, String[]> projectMetaMap = adminDao.getProjectMetaMap();
        Map<Integer, String[]> aiProjectScores = autoDao.evaluateAllProjects(allProjects);

        // 4. 주문 및 결제 관제
        List<String[]> anomalyOrders = adminDao.getAnomalyOrders();

        // 5. 회원 및 메이커 CRM
        List<String[]> memberList = adminDao.getManagedMembers();
        List<String[]> makerList = adminDao.getMakerSummaryList();
        if (withdrawnTab) {
            response.setHeader("Cache-Control", "no-store");
            String keyword = purchaseParam(request, "withdrawnKeyword");
            if (keyword.length() > 100) keyword = keyword.substring(0, 100);
            int page = Math.max(1, parseIntSafe(request.getParameter("withdrawnPage"), 1));
            request.setAttribute("withdrawnKeyword", keyword);
            request.setAttribute("withdrawnPage", page);
            try {
                List<String[]> rows = adminDao.getWithdrawnMembers(keyword, page);
                int pageSize = AdminDAO.WITHDRAWN_PAGE_SIZE;
                request.setAttribute("withdrawnHasNext", rows.size() > pageSize && page < Integer.MAX_VALUE);
                request.setAttribute("withdrawnMembers", rows.subList(0, Math.min(rows.size(), pageSize)));
            } catch (Exception e) {
                e.printStackTrace();
            }
        }

        // 6. CS 커뮤니티
        List<String[]> qnaLogs = adminDao.getAllQnaLogs();
        List<String[]> commentLogs = adminDao.getAllCommentLogs();
        List<String[]> noticeList = adminDao.getAllNotices();
        List<String[]> disputeList = adminDao.getDisputeCases();

        // 7. 스토어 전시
        List<String[]> bannerList = adminDao.getAllBanners();
        List<ProductDTO> topRankingList = adminDao.getTopRankingProjects();
        List<String[]> pushHistory = adminDao.getPushHistory();

        // 8. 시스템 로그
        List<String[]> viewLogs = adminDao.getAllViewLogs();
        Map<String, Integer> tableRowCounts = adminDao.getTableRowCounts();
        List<String[]> auditLogs = adminDao.getAuditLogs();
        Map<String, String> serverDiag = adminDao.getServerDiagnostics();

        // [AI · 오토파일럿] 자동화 스위치 상태 & 일일 자연어 브리핑
        Map<String, String[]> autoConfigs = autoDao.getAutoConfigs();
        List<String> aiBriefing = buildOverviewBriefing(overview);

        // 세션 알림(토스트 메시지) 꺼내고 비우기
        HttpSession session = request.getSession(false);
        if (session != null && session.getAttribute("adminToast") != null) {
            request.setAttribute("adminToast", session.getAttribute("adminToast"));
            session.removeAttribute("adminToast");
        }

        // 기존 속성명 유지
        request.setAttribute("adminList", adminList);
        request.setAttribute("allProjects", allProjects);
        request.setAttribute("createdDates", createdDates);
        request.setAttribute("viewLogs", viewLogs);
        request.setAttribute("commentLogs", commentLogs);
        request.setAttribute("filter", filter);

        // 8대 분류 확장 속성
        request.setAttribute("activeTab", activeTab);
        request.setAttribute("activeSub", activeSub);
        request.setAttribute("stat", stat);
        request.setAttribute("overview", overview);
        request.setAttribute("lifecycleStats", lifecycleStats);
        request.setAttribute("periodRange", periodRange);
        request.setAttribute("periodStats", periodStats);
        request.setAttribute("categoryStats", categoryStats);
        request.setAttribute("payMethodStats", payMethodStats);
        request.setAttribute("projectPerformanceReport", projectReport);
        request.setAttribute("projectMetaMap", projectMetaMap);
        request.setAttribute("aiProjectScores", aiProjectScores);
        request.setAttribute("anomalyOrders", anomalyOrders);
        request.setAttribute("memberList", memberList);
        request.setAttribute("canViewWithdrawn", canViewWithdrawn);
        request.setAttribute("makerList", makerList);
        request.setAttribute("qnaLogs", qnaLogs);
        request.setAttribute("reportLogs", adminDao.getAllReports());
        request.setAttribute("noticeList", noticeList);
        request.setAttribute("disputeList", disputeList);
        request.setAttribute("bannerList", bannerList);
        request.setAttribute("topRankingList", topRankingList);
        request.setAttribute("pushHistory", pushHistory);
        request.setAttribute("tableRowCounts", tableRowCounts);
        request.setAttribute("auditLogs", auditLogs);
        request.setAttribute("serverDiag", serverDiag);

        // AI · 자동화 속성
        request.setAttribute("autoConfigs", autoConfigs);
        request.setAttribute("aiBriefing", aiBriefing);

        // Chart.js 렌더링용 JSON 문자열
        request.setAttribute("lifecycleJson", gson.toJson(lifecycleStats));
        Map<String, Object> chartData = new LinkedHashMap<>();
        chartData.put("trend", periodStats == null ? null : periodStats.getDaily());
        chartData.put("projects", projectProgress);
        chartData.put("categories", periodStats == null ? null : periodStats.getCategoryPayments());
        request.setAttribute("adminChartDataJson", gson.toJson(chartData));
        request.setAttribute("categoryStatsJson", gson.toJson(categoryStats));
        request.setAttribute("payMethodJson", gson.toJson(payMethodStats));
        request.setAttribute("projectHistories", projectHistories);

        ActionForward forward = new ActionForward();
        forward.setRedirect(false);
        forward.setPath("./wadiz_admin.jsp");
        return forward;
    }

    // 화면 브리핑과 상단 음성 브리핑은 동일한 실제 집계값을 사용한다.
    private List<String> buildOverviewBriefing(AdminAnalyticsDTO overview) {
        List<String> lines = new ArrayList<String>();
        if (overview == null) {
            lines.add("종합 현황 집계에 실패했습니다. 데이터를 다시 조회한 후 판단해 주세요.");
            return lines;
        }
        lines.add(String.format("유효 펀딩 신청액은 %,d원, 현재 정상 결제액은 %,d원입니다. 결제액 기준 예상 수수료는 %,d원입니다.",
                overview.getApplicationAmount(), overview.getPaymentAmount(), overview.getPlatformFee()));
        String rate = overview.getDecidedProjects() == 0 ? "마감 판정 데이터가 없습니다."
                : String.format("현재 승인 상태인 마감 판정 완료 %d건 중 성공 %d건, 실패 %d건으로 펀딩 성공률은 %.1f%%입니다.",
                        overview.getDecidedProjects(), overview.getSuccessfulProjects(), overview.getFailedProjects(), overview.getFundingSuccessRate());
        lines.add(rate);
        lines.add(String.format("신규 심사 %d건, 수정 신청 %d건, 모집 진행 %d건, 마감 판정 대기 %d건입니다.",
                overview.getPendingProjects(), overview.getEditRequests(), overview.getRecruitingProjects(), overview.getAwaitingClosure()));
        lines.add(String.format("마감 성공 후 결제 대기 %d건, 결제 처리 중 %d건, 결과 미확인 %d건, 정산 검토 대기 프로젝트 %d건입니다.",
                overview.getBillingPending(), overview.getBillingProcessing(), overview.getBillingUnknown(), overview.getSettlementReviewProjects()));
        lines.add(String.format("수정 신청 %d건 중 기존 결제·예약·미확정 주문이 포함된 신청은 %d건, 취소 신청 %d건 중 해당 주문이 포함된 신청은 %d건입니다. 미답변 문의는 %d건입니다.",
                overview.getEditRequests(), overview.getAffectedEditRequests(), overview.getCancelRequests(), overview.getAffectedCancelRequests(), overview.getWaitingQnaCount()));
        lines.add(String.format("환불 상태 주문은 %d건이며, 결제 완료일 미기록 주문 %d건이 포함되어 있습니다. 실제 환불 완료액은 이 상태만으로 확인할 수 없습니다.",
                overview.getRefundStateOrders(), overview.getRefundWithoutPaidAtOrders()));
        lines.add(String.format("참고 신호로 이상거래 규칙 감지 주문 %d건, 저평점 리뷰 %d건이 기록되어 있습니다. 미처리 건수를 의미하지는 않습니다.",
                overview.getAnomalySignals(), overview.getLowRatingSignals()));
        return lines;
    }

    private void financeHistory(HttpServletRequest request, HttpServletResponse response, Gson gson, String mode)
            throws Exception {
        response.setHeader("Cache-Control", "no-store");
        HttpSession session = request.getSession(false);
        if (FundingWeb.user(session) == null) {
            response.sendError(HttpServletResponse.SC_UNAUTHORIZED);
            return;
        }
        if (!"admin".equalsIgnoreCase(String.valueOf(session.getAttribute("role")))) {
            response.sendError(HttpServletResponse.SC_FORBIDDEN);
            return;
        }
        AdminPurchaseDAO dao = new AdminPurchaseDAO();
        int page = parseIntSafe(request.getParameter("page"), 1);
        String keyword = purchaseParam(request, "keyword");
        String payment = purchaseParam(request, "payment");
        String sort = purchaseParam(request, "sort");
        try {
            Map<String, Object> data;
            if ("settlementProjects".equals(mode)) {
                data = new AdminSettlementListDAO().projects(keyword, !"all".equals(request.getParameter("scope")),
                        purchaseParam(request, "stage"), purchaseParam(request, "status"), sort, page);
            } else if ("purchaseProjects".equals(mode)) {
                data = dao.projects(keyword, purchaseParam(request, "stage"), payment, sort, page,
                        "all".equals(request.getParameter("scope")));
            } else {
                int productId = parseIntSafe(request.getParameter("productId"), 0);
                String from = purchaseParam(request, "from");
                String to = purchaseParam(request, "to");
                LocalDate fromDate = from.isEmpty() ? null : LocalDate.parse(from);
                LocalDate toDate = to.isEmpty() ? null : LocalDate.parse(to);
                if (productId <= 0 || (fromDate != null && toDate != null && fromDate.isAfter(toDate))) {
                    response.sendError(HttpServletResponse.SC_BAD_REQUEST);
                    return;
                }
                data = dao.orders(productId, keyword, payment, purchaseParam(request, "reward"),
                        fromDate, toDate, sort, page);
            }
            writeJson(response, gson.toJson(data));
        } catch (DateTimeParseException e) {
            response.sendError(HttpServletResponse.SC_BAD_REQUEST);
        } catch (SQLException e) {
            e.printStackTrace();
            response.sendError(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
        }
    }

    private String purchaseParam(HttpServletRequest request, String name) {
        String value = request.getParameter(name);
        return value == null ? "" : value.trim();
    }

    private void writeJson(HttpServletResponse response, String json) throws Exception {
        response.setContentType("application/json; charset=UTF-8");
        PrintWriter out = response.getWriter();
        out.print(json);
        out.flush();
    }

    private void exportCsv(HttpServletResponse response, AdminDAO adminDao, String target) throws Exception {
        String fileName = "wadiz_" + target + "_export.csv";
        response.setContentType("text/csv; charset=UTF-8");
        response.setHeader("Content-Disposition", "attachment; filename=\"" + URLEncoder.encode(fileName, "UTF-8") + "\"");

        PrintWriter out = response.getWriter();
        out.write('\uFEFF');

        if ("settlement".equals(target)) {
            out.println("프로젝트ID,프로젝트명,메이커,목표금액,펀딩액,달성률(%),수수료(20%),메이커정산액(80%),공정단계,정산상태,정산일시");
            for (String[] r : adminDao.getSettlementProjects()) {
                out.println(csvJoin(r[0], r[1], r[2], r[3], r[4], r[5], r[6], r[7], r[9], r[10], r[11]));
            }
        } else if ("members".equals(target)) {
            out.println("회원ID,이름,권한,계정상태,포인트,쿠폰수,주문건수,누적결제액,가입일");
            for (String[] r : adminDao.getAllMembers()) {
                out.println(csvJoin(r));
            }
        } else if ("audit".equals(target)) {
            out.println("로그ID,관리자,작업유형,대상유형,대상ID,상세내용,처리일시");
            for (String[] r : adminDao.getAuditLogs()) {
                out.println(csvJoin(r));
            }
        } else {
            out.println("주문번호,회원ID,서포터명,프로젝트ID,프로젝트명,리워드명,수량,결제금액,결제수단,결제상태,결제일시,배송지");
            for (String[] r : adminDao.getAllOrderLogs()) {
                out.println(csvJoin(r));
            }
        }
        out.flush();
    }

    private void exportAnalyticsCsv(HttpServletRequest request, HttpServletResponse response) throws Exception {
        HttpSession session = request.getSession(false);
        if (session == null || !("ADMIN".equalsIgnoreCase(String.valueOf(session.getAttribute("role")))
                || "admin".equalsIgnoreCase(String.valueOf(session.getAttribute("user_id"))))) {
            response.sendError(HttpServletResponse.SC_FORBIDDEN, "관리자 로그인 후 다운로드할 수 있습니다.");
            return;
        }
        String target = request.getParameter("target");
        if (!AdminAnalyticsCsv.isSupported(target)) {
            response.sendError(HttpServletResponse.SC_BAD_REQUEST, "지원하지 않는 분석 보고서입니다.");
            return;
        }
        String selected = request.getParameter("period");
        if (selected == null) selected = (String) session.getAttribute("adminAnalyticsPeriod");
        AdminPeriodDTO.Range range = AdminPeriodDTO.Range.fromCode(selected);
        AdminPeriodDTO period = new AdminAnalyticsDAO().getPeriodStats(range);
        AdminProjectPerformanceDTO.Report report = "projects".equals(target) && period != null
                ? new AdminProjectPerformanceDTO.Report(period.getProjectPerformance(), request.getParameter("analyticsKeyword"),
                    request.getParameter("analyticsCategory"), request.getParameter("analyticsSort"), 1) : null;
        if (!AdminAnalyticsCsv.isAvailable(target, period, report)) {
            response.sendError(HttpServletResponse.SC_SERVICE_UNAVAILABLE, "분석 집계에 실패했습니다. 다시 조회해 주세요.");
            return;
        }
        String stamp = period.getCurrentWindow().getUntil().format(java.time.format.DateTimeFormatter.ofPattern("yyyyMMdd_HHmmss"));
        response.setContentType("text/csv; charset=UTF-8");
        response.setHeader("Cache-Control", "no-store");
        response.setHeader("Content-Disposition", "attachment; filename=\"wadiz_analytics_" + target + "_" + range.getCode() + "_" + stamp + ".csv\"");
        AdminAnalyticsCsv.write(response.getWriter(), target, period, report);
    }

    private String csvJoin(String... cols) {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < cols.length; i++) {
            if (i > 0) sb.append(",");
            String val = cols[i] != null ? cols[i].replace("\"", "\"\"").replace("\r", " ").replace("\n", " ") : "";
            sb.append("\"").append(val).append("\"");
        }
        return sb.toString();
    }

    private String resolveAdminId(HttpServletRequest request) {
        String uid = FundingWeb.user(request.getSession(false));
        if (uid != null && !uid.trim().isEmpty()) {
            return uid.trim();
        }
        return "admin";
    }

    private int parseIntSafe(String s, int def) {
        try { return Integer.parseInt(s); } catch (Exception e) { return def; }
    }
}
