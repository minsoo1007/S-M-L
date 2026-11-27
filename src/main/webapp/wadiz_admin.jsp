<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.text.NumberFormat, wadiz.product.dto.ProductDTO, wadiz.admin.dto.AdminStatDTO, wadiz.admin.dto.AdminAnalyticsDTO, wadiz.admin.dto.AdminPeriodDTO, wadiz.admin.dto.AdminProjectPerformanceDTO" %>
<%!
    private String esc(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;")
                .replace("<", "&lt;")
                .replace(">", "&gt;")
                .replace("\"", "&quot;")
                .replace("'", "&#39;");
    }
    private long parseLongSafe(String s) {
        try { return Long.parseLong(s); } catch (Exception e) { return 0L; }
    }
    private int parseIntSafe(String s) {
        try { return Integer.parseInt(s); } catch (Exception e) { return 0; }
    }
    private String periodComparison(long current, Long previous, String unit) {
        if (previous == null) return "전체 기간은 비교 대상 없음";
        String prior = "이전 동일 기간 " + NumberFormat.getInstance(Locale.KOREA).format(previous) + unit;
        Double rate = AdminPeriodDTO.changeRate(current, previous);
        if (rate == null) return prior + " · " + (current == 0 ? "증감 없음" : "증감률 산정 불가(기준 0)");
        return prior + " · " + String.format(Locale.KOREA, "%+.1f%%", rate);
    }
%>
<%
    request.setCharacterEncoding("UTF-8");

    List<ProductDTO> adminList = (List<ProductDTO>) request.getAttribute("adminList");
    if (adminList == null) {
        String f = request.getParameter("filter");
        response.sendRedirect("Admin.wa" + (f != null ? "?filter=" + f : ""));
        return;
    }

    List<ProductDTO> allProjects = (List<ProductDTO>) request.getAttribute("allProjects");
    if (allProjects == null) allProjects = adminList;

    AdminStatDTO stat = (AdminStatDTO) request.getAttribute("stat");
    if (stat == null) stat = new AdminStatDTO();
    AdminAnalyticsDTO overview = (AdminAnalyticsDTO) request.getAttribute("overview");
    AdminPeriodDTO.Range periodRange = (AdminPeriodDTO.Range) request.getAttribute("periodRange");
    if (periodRange == null) periodRange = AdminPeriodDTO.Range.WEEK;
    AdminPeriodDTO periodStats = (AdminPeriodDTO) request.getAttribute("periodStats");

    Map<Integer, String> createdDates = (Map<Integer, String>) request.getAttribute("createdDates");
    if (createdDates == null) createdDates = new HashMap<Integer, String>();

    Map<Integer, String[]> projectMetaMap = (Map<Integer, String[]>) request.getAttribute("projectMetaMap");
    if (projectMetaMap == null) projectMetaMap = new HashMap<Integer, String[]>();

    Map<Integer, String[]> aiProjectScores = (Map<Integer, String[]>) request.getAttribute("aiProjectScores");
    if (aiProjectScores == null) aiProjectScores = new HashMap<Integer, String[]>();

    List<String[]> categoryStats = (List<String[]>) request.getAttribute("categoryStats");

    AdminProjectPerformanceDTO.Report projectReport = (AdminProjectPerformanceDTO.Report) request.getAttribute("projectPerformanceReport");
    if (projectReport == null) projectReport = new AdminProjectPerformanceDTO.Report(null, null, null, null, 1);



    List<String[]> anomalyOrders = (List<String[]>) request.getAttribute("anomalyOrders");
    if (anomalyOrders == null) anomalyOrders = new ArrayList<String[]>();

    List<String[]> memberList = (List<String[]>) request.getAttribute("memberList");
    if (memberList == null) memberList = new ArrayList<String[]>();
    boolean canViewWithdrawn = Boolean.TRUE.equals(request.getAttribute("canViewWithdrawn"));
    List<String[]> withdrawnMembers = (List<String[]>) request.getAttribute("withdrawnMembers");
    String withdrawnKeyword = (String) request.getAttribute("withdrawnKeyword");
    Integer withdrawnPage = (Integer) request.getAttribute("withdrawnPage");
    boolean withdrawnHasNext = Boolean.TRUE.equals(request.getAttribute("withdrawnHasNext"));

    List<String[]> makerList = (List<String[]>) request.getAttribute("makerList");
    if (makerList == null) makerList = new ArrayList<String[]>();

    List<String[]> qnaLogs = (List<String[]>) request.getAttribute("qnaLogs");
    if (qnaLogs == null) qnaLogs = new ArrayList<String[]>();
    
    List<String[]> reportLogs = (List<String[]>) request.getAttribute("reportLogs");
    if (reportLogs == null) reportLogs = new ArrayList<String[]>();

    List<String[]> commentLogs = (List<String[]>) request.getAttribute("commentLogs");
    if (commentLogs == null) commentLogs = new ArrayList<String[]>();

    List<String[]> noticeList = (List<String[]>) request.getAttribute("noticeList");
    if (noticeList == null) noticeList = new ArrayList<String[]>();

    List<String[]> disputeList = (List<String[]>) request.getAttribute("disputeList");
    if (disputeList == null) disputeList = new ArrayList<String[]>();

    List<String[]> viewLogs = (List<String[]>) request.getAttribute("viewLogs");
    if (viewLogs == null) viewLogs = new ArrayList<String[]>();

    Map<String, Integer> tableRowCounts = (Map<String, Integer>) request.getAttribute("tableRowCounts");
    if (tableRowCounts == null) tableRowCounts = new LinkedHashMap<String, Integer>();

    List<String[]> auditLogs = (List<String[]>) request.getAttribute("auditLogs");
    if (auditLogs == null) auditLogs = new ArrayList<String[]>();

    List<String[]> projectHistories = (List<String[]>) request.getAttribute("projectHistories");
    if (projectHistories == null) projectHistories = new ArrayList<String[]>();

    Map<String, String> serverDiag = (Map<String, String>) request.getAttribute("serverDiag");
    if (serverDiag == null) serverDiag = new LinkedHashMap<String, String>();

    Map<String, String[]> autoConfigs = (Map<String, String[]>) request.getAttribute("autoConfigs");
    if (autoConfigs == null) autoConfigs = new LinkedHashMap<String, String[]>();

    List<String> aiBriefing = (List<String>) request.getAttribute("aiBriefing");
    if (aiBriefing == null) aiBriefing = new ArrayList<String>();

    String filter = (String) request.getAttribute("filter");
    if (filter == null) filter = "ALL";
    String activeTab = (String) request.getAttribute("activeTab");
    if (activeTab == null || activeTab.isEmpty()) activeTab = "dashboard";
    String activeSub = (String) request.getAttribute("activeSub");
    if (activeSub == null) activeSub = "";

    String adminToast = (String) request.getAttribute("adminToast");

    String adminChartDataJson = (String) request.getAttribute("adminChartDataJson");
    if (adminChartDataJson == null) adminChartDataJson = "{}";

    NumberFormat nf = NumberFormat.getInstance();

    int totalReviewTodo = stat.getPendingProjects() + stat.getChangeReqProjects();
    String savedApiKey = autoConfigs.containsKey("GEMINI_API_KEY") ? autoConfigs.get("GEMINI_API_KEY")[0] : "";
    boolean isDbHealthy = serverDiag.get("dbStatus") != null && serverDiag.get("dbStatus").startsWith("CONNECTED");
%>
<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>S-M-L AI 자동화 관리자 관제 센터</title>
    <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css" />
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/wadiz_style.css?v=12">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/admin_autopilot.css?v=8">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/admin_purchase_history.css?v=4">
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/notify.css?v=1">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/responsive.css?v=1">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/admin.css?v=12">
</head>
<body class="adm-body" data-initial-tab="<%= esc(activeTab) %>" data-initial-sub="<%= esc(activeSub) %>">
<!-- 관리자 페이지 앱/모바일 크기 접근 차단 오버레이 -->
<div id="adminPcOnlyOverlay" style="display:none;" role="alert" aria-modal="true" >
    <div class="pc-only-box">
        <div class="pc-only-icon">💻</div>
        <h2>웹에서만 관리가 가능합니다</h2>
        <p>
            관리자 페이지는 <strong>웹 버전</strong>에서만<br>
            사용 가능합니다.
        </p>
        <a href="Main.wa" class="pc-only-btn">확인</a>
    </div>
</div>


<!-- 상단 통합 네비게이션 -->
<header class="adm-topbar">
    <div class="adm-brand">
        <i class="fa-solid fa-robot adm-page-icon-mint"></i>
        <span>S-M-L AI 운영 관제 센터</span>
        <span class="adm-brand-pill">3대 분류 · 6개 메뉴 · 무인 오토파일럿</span>
    </div>
    <div class="adm-top-actions">
        <%@ include file="wadiz_notify.jsp" %>
        <a href="Support.wa" class="adm-top-link">🎧 고객센터</a>
        <a href="Maker.wa" class="adm-top-link">🛠️ 메이커 스튜디오</a>
        <a href="Main.wa" class="adm-top-link mint">← 메인 스토어</a>
    </div>
</header>

<div class="adm-shell">

    <!-- 좌측 3대 분류 · 6개 메뉴 사이드바 -->
    <aside class="adm-sidebar">

        <div class="adm-side-caption">1. 업무</div>
        <button type="button" class="adm-nav-btn" id="nav-projects" data-admin-action="tab" data-admin-tab="projects" data-admin-sub="proj-1">
            <span class="adm-nav-left"><i class="fa-solid fa-clipboard-check"></i>프로젝트 심사</span>
            <span class="adm-nav-badge <%= totalReviewTodo > 0 ? "warn" : "" %>"><%= totalReviewTodo %></span>
        </button>
        <button type="button" class="adm-nav-btn" id="nav-finance" data-admin-action="tab" data-admin-tab="finance" data-admin-sub="fin-1">
            <span class="adm-nav-left"><i class="fa-solid fa-won-sign"></i>재무 · 결제</span>
            <span class="adm-nav-badge <%= !anomalyOrders.isEmpty() ? "danger" : "" %>"><%= !anomalyOrders.isEmpty() ? ("주의 " + anomalyOrders.size()) : "20/80" %></span>
        </button>

        <div class="adm-side-caption adm-page-caption-space">2. 관리</div>
        <button type="button" class="adm-nav-btn" id="nav-crm" data-admin-action="tab" data-admin-tab="crm" data-admin-sub="crm-1">
            <span class="adm-nav-left"><i class="fa-solid fa-users"></i>회원 관리</span>
            <span class="adm-nav-badge"><%= stat.getTotalMembers() %></span>
        </button>
        <button type="button" class="adm-nav-btn" id="nav-cs" data-admin-action="tab" data-admin-tab="cs" data-admin-sub="cs-1">
            <span class="adm-nav-left"><i class="fa-solid fa-headset"></i>게시판 관리</span>
            <span class="adm-nav-badge <%= stat.getWaitingQnaCount() > 0 ? "warn" : "" %>"><%= stat.getWaitingQnaCount() %></span>
        </button>

        <div class="adm-side-caption adm-page-caption-space">3. 분석</div>
        <button type="button" class="adm-nav-btn" id="nav-dashboard" data-admin-action="tab" data-admin-tab="dashboard" data-admin-sub="dash-1">
            <span class="adm-nav-left"><i class="fa-solid fa-gauge-high"></i>종합 브리핑 · 통계</span>
            <span class="adm-nav-badge">요약</span>
        </button>
        <button type="button" class="adm-nav-btn" id="nav-system" data-admin-action="tab" data-admin-tab="system" data-admin-sub="sys-1">
            <span class="adm-nav-left"><i class="fa-solid fa-server"></i>시스템 로그 · 백업</span>
            <span class="adm-nav-badge"><%= isDbHealthy ? "정상" : "점검" %></span>
        </button>

        <!-- 사이드바 하단: 전역 AI 오토파일럿 관제 박스 -->
        <div class="adm-side-autopilot">
            <h4 class="adm-page-ai-heading"><i class="fa-solid fa-robot adm-page-icon-mint"></i> AI 무인 오토파일럿</h4>
            <div class="adm-page-ai-status">
                ● 1시간 주기 백그라운드 자동 운영 중
            </div>

            <label class="adm-page-tts-label">
                <input type="checkbox" id="ttsEnabledChk" class="adm-page-tts-check">
                <span>🔊 완료 알림 음성 듣기</span>
            </label>

            <div class="adm-page-ai-buttons">
                <button type="button" class="adm-btn adm-btn-purple adm-page-ai-button" data-admin-action="briefing">
                    <i class="fa-solid fa-volume-high"></i> 오늘 브리핑 듣기
                </button>
                <button type="button" class="adm-btn adm-btn-mint adm-page-ai-button" data-admin-action="ai-command" data-admin-command="RUN_AUTOPILOT_ALL" data-admin-danger="false">
                    <i class="fa-solid fa-bolt"></i> 전체 오토파일럿 실행
                </button>
            </div>
        </div>
    </aside>

    <!-- 우측 메인 컨텐츠 -->
    <main class="adm-main">

        <% if (adminToast != null && !adminToast.isEmpty()) { %>
            <div class="adm-toast" id="adminToastBox">
                <span><i class="fa-solid fa-circle-check"></i> <%= esc(adminToast) %></span>
                <button type="button" data-admin-action="notice-dismiss" class="adm-page-notice-dismiss">✕</button>
            </div>
        <% } %>

        <!-- 현재 탭에 맞는 AI 퀵 액션 바 (불필요한 탭에서는 자동 숨김) -->
        <div id="admContextAiBar" class="adm-page-context-bar">
            <div class="adm-page-context-title">
                <i class="fa-solid fa-wand-magic-sparkles adm-page-icon-mint"></i>
                <span id="admContextAiLabel">AI 퀵 액션</span>
            </div>
            <div class="adm-page-context-actions">
                <button type="button" class="adm-btn adm-btn-sm adm-btn-green adm-ctx-btn" data-tabs="projects" data-admin-action="ai-command" data-admin-command="SMART_BATCH_REVIEW" data-admin-danger="false">
                    <i class="fa-solid fa-check-double"></i> AI 일괄 심사 (승인·반려·수정·무결제취소)
                </button>
                <button type="button" class="adm-btn adm-btn-sm adm-btn-blue adm-ctx-btn" data-tabs="cs" data-admin-action="ai-command" data-admin-command="AUTO_CS_ANSWER_ALL" data-admin-danger="false">
                    <i class="fa-solid fa-comments"></i> 미답변 문의 AI 일괄 답변 (<%= stat.getWaitingQnaCount() %>건)
                </button>
                <button type="button" class="adm-btn adm-btn-sm adm-btn-dark adm-ctx-btn" data-tabs="finance" data-admin-action="ai-command" data-admin-command="AUTO_SETTLE_ALL" data-admin-danger="false">
                    <i class="fa-solid fa-won-sign"></i> 마감 프로젝트 일괄 정산 (80%)
                </button>
                <button type="button" class="adm-btn adm-btn-sm adm-btn-red adm-ctx-btn" data-tabs="finance" data-admin-action="ai-command" data-admin-command="AUTO_REFUND_ALL" data-admin-danger="true">
                    <i class="fa-solid fa-rotate-left"></i> 미달성 마감 일괄 환불
                </button>
                <button type="button" class="adm-btn adm-btn-sm adm-btn-outline adm-ctx-btn adm-page-context-button" data-tabs="finance,dashboard" data-admin-action="ai-command" data-admin-command="EXPORT_CSV:orders" data-admin-danger="false">
                    <i class="fa-solid fa-file-excel"></i> 매출 엑셀 다운로드
                </button>
            </div>
        </div>

        <!-- AI 실행 결과 및 음성 브리핑 출력 박스 -->
        <div id="aiReplyBox" class="adm-ai-reply adm-page-ai-reply"></div>


        <!-- =================================================================
             [1. 업무 > 프로젝트 심사] (단일 통합 관제)
             ================================================================= -->
        <section class="adm-section" id="sec-projects">
            <div class="adm-sec-header">
                <h2>📋 프로젝트 통합 심사 및 공정 관리</h2>
            </div>

            <div class="adm-sub-panel active" id="sub-proj-1">
                <%
	                // ▼ 추가: 상태(수정/신규) 상관없이 등록일 최신순으로 정렬 ▼
	                final Map<Integer, String> sortDateMap = createdDates;
	                List<ProductDTO> sortedAdminList = new ArrayList<ProductDTO>(adminList);
	                sortedAdminList.sort((a, b) -> {
	                    String da = sortDateMap.getOrDefault(a.getId(), "");
	                    String db = sortDateMap.getOrDefault(b.getId(), "");
	                    int cmp = db.compareTo(da); // 기본값: 날짜 최신순
	                    return cmp != 0 ? cmp : Integer.compare(b.getId(), a.getId());
	                });
	                Set<String> projCategories = new TreeSet<String>();
	                for (ProductDTO cp : sortedAdminList) {
	                    if (cp.getCategory() != null && !cp.getCategory().trim().isEmpty()) {
	                        projCategories.add(cp.getCategory().trim());
	                    }
	                }
	                adminList = sortedAdminList;

	                Map<Integer, List<String[]>> historyByPid = new HashMap<Integer, List<String[]>>();
	                for (String[] h : projectHistories) {
	                    int hPid = parseIntSafe(h[1]);
	                    historyByPid.computeIfAbsent(hPid, k -> new ArrayList<String[]>()).add(h);
	                }
	                Map<String, Integer> titleCountMap = new HashMap<String, Integer>();
	                for (ProductDTO p : adminList) {
	                    String normTitle = p.getTitle() != null ? p.getTitle().trim().toLowerCase() : "";
	                    if (!normTitle.isEmpty()) {
	                        titleCountMap.put(normTitle, titleCountMap.getOrDefault(normTitle, 0) + 1);
	                    }
	                }
	                int dupProductCnt = 0;
	                for (ProductDTO p : adminList) {
	                    String normTitle = p.getTitle() != null ? p.getTitle().trim().toLowerCase() : "";
	                    if (titleCountMap.getOrDefault(normTitle, 0) > 1) dupProductCnt++;
	                }
	                int regTotalCnt = 0, editTotalCnt = 0, cancelTotalCnt = 0;
	                for (ProductDTO ap : allProjects) {
	                    String ast = ap.getStatus() != null ? ap.getStatus().toUpperCase() : "APPROVED";
	                    String[] ameta = projectMetaMap.get(ap.getId());
	                    String areason = (ameta != null && ameta[0] != null) ? ameta[0] : "";
	                    List<String[]> ahist = historyByPid.get(ap.getId());
	                    String alast = (ahist != null && !ahist.isEmpty() && ahist.get(0)[2] != null) ? ahist.get(0)[2].toUpperCase() : "";
	                    boolean aEditRej = "EDIT_REJECTED".equals(alast) || areason.startsWith("[수정반려]");
	                    boolean aCancelRej = "CANCEL_REJECTED".equals(alast) || areason.startsWith("[취소반려]");

	                    if ("EDIT_REQ".equals(ast) || "EDIT_ALLOWED".equals(ast) || ("APPROVED".equals(ast) && aEditRej)) {
	                        editTotalCnt++;
	                    } else if ("CANCEL_REQ".equals(ast) || "CANCELED".equals(ast) || ("APPROVED".equals(ast) && aCancelRej)) {
	                        cancelTotalCnt++;
	                    } else {
	                        regTotalCnt++;
	                    }
	                }
                %>
                
                <div class="adm-card adm-page-duplicate-card">
                    <div class="adm-page-duplicate-heading">
                        <div>
                            <div class="adm-page-duplicate-title">
                                <i class="fa-solid fa-robot"></i> AI 심사 자동화 관리칸
                            </div>
                            <div class="adm-page-duplicate-description">
                                등록 대기 <strong><%= stat.getPendingProjects() %>건</strong> ·
                                수정 신청 <strong><%= stat.getEditReqProjects() %>건</strong> ·
                                취소 신청 <strong><%= stat.getCancelReqProjects() %>건</strong>
                                <span class="adm-page-duplicate-note">(AI 자동 승인 후에도 아래 목록에서 언제든 사후 반려 가능)</span>
                            </div>
                        </div>
                        <div class="adm-page-duplicate-actions">
						    <button type="button" class="adm-btn adm-btn-sm adm-btn-outline" data-admin-action="tab" data-admin-tab="system" data-admin-sub="sys-3">
						        <i class="fa-solid fa-rotate-left"></i> AI 처리 이력 · 원복 보기
						    </button>
						</div>
                    </div>
                </div>

                <div class="adm-card">
                    <!-- 프로젝트 심사 통합 검색 · 필터 바 -->
                    <div class="adm-page-project-filters">
                        <div class="adm-page-project-filter-grid">
                            <div class="adm-page-search-field">
                                <label class="adm-page-filter-label">프로젝트 검색</label>
                                <input type="text" id="projSearchInput" class="adm-input adm-page-search-input" placeholder="프로젝트명, 메이커, ID"
                                       data-admin-enter="project-filter">
                            </div>
                            <div class="adm-page-category-field">
                                <label class="adm-page-filter-label">카테고리</label>
                                <select id="projCategoryFilter" class="adm-select adm-page-filter-select">
                                    <option value="">전체</option>
                                    <% for (String cat : projCategories) { %>
                                        <option value="<%= esc(cat) %>"><%= esc(cat) %></option>
                                    <% } %>
                                </select>
                            </div>
                            <div class="adm-page-dates-field">
                                <label class="adm-page-filter-label">등록일 기간</label>
                                <div class="adm-page-date-range">
                                    <input type="date" id="projDateFrom" class="adm-input adm-page-date-input">
                                    <span class="adm-page-date-separator">~</span>
                                    <input type="date" id="projDateTo" class="adm-input adm-page-date-input">
                                </div>
                            </div>
                            <div class="adm-page-state-field">
                                <label class="adm-page-filter-label">요청사항</label>
                                <select id="projReqFilter" class="adm-select adm-page-filter-select">
                                    <option value="">전체</option>
                                    <option value="NEW">등록요청</option>
                                    <option value="EDIT">수정요청</option>
                                    <option value="CANCEL">취소요청</option>
                                </select>
                            </div>
                            <div class="adm-page-state-field">
                                <label class="adm-page-filter-label">심사 상태</label>
                                <select id="projStateFilter" class="adm-select adm-page-filter-select">
                                    <option value="">전체</option>
                                    <option value="승인 대기">승인 대기</option>
                                    <option value="승인 완료">승인 완료</option>
                                    <option value="승인 거부">승인 거부</option>
                                </select>
                            </div>
                            <div class="adm-page-sort-field">
                                <label class="adm-page-filter-label">정렬</label>
                                <select id="projSortFilter" class="adm-select adm-page-filter-select">
                                    <option value="DATE_DESC" selected>날짜 최신순</option>
                                    <option value="DATE_ASC">날짜 오래된순</option>
                                    <option value="WAIT_FIRST">승인 대기 우선</option>
                                    <option value="ID_DESC">프로젝트 ID 최신순</option>
                                    <option value="ID_ASC">프로젝트 ID 오래된순</option>
                                </select>
                            </div>
                            <div class="adm-page-filter-actions">
                                <button type="button" class="adm-btn adm-btn-dark adm-page-filter-apply" data-admin-action="project-filter">조회</button>
                                <button type="button" class="adm-btn adm-btn-outline adm-page-filter-reset" data-admin-action="project-reset">초기화</button>
                            </div>
                        </div>
                    </div>
					<!--일괄 승인, 일괄 반려 체크박스 기능 추가-->
                    <div class="adm-page-project-results">
                        <div class="adm-page-project-counts">
                            <strong id="projResultCount" class="adm-page-result-count">프로젝트 <%= adminList.size() %>건</strong>
                            <span id="projSelectedCount" class="adm-page-selected-count">(선택 0건)</span>
                            <button type="button" class="adm-btn adm-btn-sm adm-btn-green" data-admin-action="bulk-review" data-admin-decision="APPROVE">
                                <i class="fa-solid fa-check"></i> 선택 일괄 승인
                            </button>
                            <button type="button" class="adm-btn adm-btn-sm adm-btn-amber" data-admin-action="bulk-review" data-admin-decision="REJECT">
                                <i class="fa-solid fa-xmark"></i> 선택 일괄 반려
                            </button>
                        </div>
                        <span class="adm-page-selected-note">요청사항 버튼을 클릭하면 상세 폼 확인 및 개별 승인·반려가 가능합니다.</span>
                    </div>

                    <div class="adm-table-wrap">
                      <table class="adm-table" id="tbl-proj-1">
                            <thead>
                                <tr>
                                <th class="adm-page-checkbox-heading">
                                        <input type="checkbox" id="projCheckAll" data-admin-action="check-all" title="현재 목록 전체 선택">
                                    </th>
                                    <th>날짜</th>
                                    <th>ID</th>
                                    <th>프로젝트</th>
                                    <th class="adm-page-centered-cell">요청사항 (클릭)</th>
                                    <th class="adm-page-centered-cell">상태</th>
                                    <th>모금현황</th>
                                </tr>
                            </thead>
                            <tbody>
                                <% if (adminList.isEmpty()) { %>
                                    <tr><td colspan="7" class="adm-page-project-empty">해당 조건의 프로젝트가 없습니다.</td></tr>
                                <% } else { for (ProductDTO p : adminList) {
                                    String[] ai = aiProjectScores.get(p.getId());
                                    String rejectDraft = ai != null ? ai[3] : "";
                                    String regDate = createdDates.get(p.getId());
                                    if (regDate == null) regDate = "-";
                                    String dateOnly = regDate.length() >= 10 ? regDate.substring(0, 10) : "";

                                    String[] meta = projectMetaMap.get(p.getId());
                                    String metaReason = (meta != null && meta[0] != null) ? meta[0] : "";

                                    String normTitle = p.getTitle() != null ? p.getTitle().trim().toLowerCase() : "";
                                    boolean isDupTitle = titleCountMap.getOrDefault(normTitle, 0) > 1;
                                    List<String[]> pHistList = historyByPid.get(p.getId());
                                    boolean hasHistory = (pHistList != null && !pHistList.isEmpty());
                                    String latestNote = hasHistory && pHistList.get(0)[14] != null ? pHistList.get(0)[14] : "";
                                    String displayReason = !metaReason.isEmpty() ? metaReason : (!latestNote.isEmpty() ? latestNote : "별도 기재된 요청 사유가 없습니다.");

                                    String st = p.getStatus() != null ? p.getStatus().toUpperCase() : "APPROVED";

                                    String latestAct = (hasHistory && pHistList.get(0)[2] != null) ? pHistList.get(0)[2].toUpperCase() : "";
                                    boolean isEditRejected = "EDIT_REJECTED".equals(latestAct) || metaReason.startsWith("[수정반려]");
                                    boolean isCancelRejected = "CANCEL_REJECTED".equals(latestAct) || metaReason.startsWith("[취소반려]");

                                    String reqType = "등록요청";
                                    String reqKey = "NEW";
                                    String reqBtnClass = "adm-page-request-button-new";
                                    if ("EDIT_REQ".equals(st) || "EDIT_ALLOWED".equals(st) || ("APPROVED".equals(st) && isEditRejected)) {
                                        reqType = "수정요청";
                                        reqKey = "EDIT";
                                        reqBtnClass = "adm-page-request-button-edit";
                                    } else if ("CANCEL_REQ".equals(st) || "CANCELED".equals(st) || ("APPROVED".equals(st) && isCancelRejected)) {
                                        reqType = "취소요청";
                                        reqKey = "CANCEL";
                                        reqBtnClass = "adm-page-request-button-cancel";
                                    }

                                    String stateLabel = "승인 완료";
                                    String statePill = "pill-ok";
                                    if ("PENDING".equals(st) || "EDIT_REQ".equals(st) || "CANCEL_REQ".equals(st)) {
                                        stateLabel = "승인 대기";
                                        statePill = "pill-warn";
                                    } else if ("REJECTED".equals(st) || ("APPROVED".equals(st) && (isEditRejected || isCancelRejected))) {
                                        stateLabel = "승인 거부";
                                        statePill = "pill-bad";
                                    } 
                                %>
                                    <tr class="proj-main-row"
                                        data-pid="<%= p.getId() %>"
                                        data-date="<%= esc(regDate) %>"
                                        data-category="<%= esc(p.getCategory() != null ? p.getCategory().trim() : "") %>"
                                        data-req="<%= reqKey %>"
                                        data-state="<%= stateLabel %>"
                                        data-search="<%= esc((p.getTitle() + " " + p.getMaker() + " " + p.getId()).toLowerCase()) %>">
                                        <!-- 0. 선택 체크박스 -->
                                        <td class="adm-page-centered-cell">
                                            <input type="checkbox" class="proj-row-chk"
                                                   value="<%= p.getId() %>"
                                                   data-req="<%= reqKey %>"
                                                   data-admin-change="selection">
                                        </td>
                                        <!-- 1. 날짜 -->
                                        <td class="adm-page-muted-nowrap"><%= esc(regDate) %></td>

                                        <!-- 2. ID -->
                                        <td class="adm-page-nowrap"><strong>#<%= p.getId() %></strong></td>

                                        <!-- 3. 프로젝트 -->
                                        <td>
                                            <a href="Detail.wa?id=<%= p.getId() %>" class="adm-page-project-title"><%= esc(p.getTitle()) %></a>
                                            <% if (isDupTitle) { %>
                                                <span class="adm-pill pill-bad adm-page-duplicate-pill">중복등록</span>
                                            <% } %>
                                            <% if (hasHistory) { %>
                                                <button type="button" class="adm-btn adm-btn-sm adm-btn-outline adm-page-history-button"
                                                        data-admin-action="history" data-admin-project-id="<%= p.getId() %>">이력 <%= pHistList.size() %>건 ▾</button>
                                            <% } %>
                                        </td>

                                        <!-- 4. 요청사항 (클릭 시 등록폼/수정폼/취소사유 + 승인·반려 모달 오픈) -->
                                        <td class="adm-page-centered-nowrap">
                                            <button type="button"
                                                    class="adm-btn adm-btn-sm adm-page-request-button <%= reqBtnClass %>"
                                                    data-pid="<%= p.getId() %>"
                                                    data-reqkey="<%= reqKey %>"
                                                    data-reqlabel="<%= reqType %>"
                                                    data-statelabel="<%= stateLabel %>"
                                                    data-title="<%= esc(p.getTitle()) %>"
                                                    data-maker="<%= esc(p.getMaker()) %>"
                                                    data-category="<%= esc(p.getCategory()) %>"
                                                    data-target="<%= nf.format(p.getTargetAmount()) %>원"
                                                    data-total="<%= nf.format(p.getTotalAmount()) %>원 (<%= p.getAchievementRate() %>%)"
                                                    data-remday="<%= p.getRemainingDay() > 0 ? "D-" + p.getRemainingDay() + "일" : "마감" %>"
                                                    data-core="<%= esc(p.getCoreMessage()) %>"
                                                    data-reason="<%= esc(displayReason) %>"
                                                    data-draft="<%= esc(rejectDraft) %>"
                                                    data-admin-action="review-open">
                                                <%= reqType %> 📋
                                            </button>
                                        </td>

                                        <!-- 5. 상태 (버튼 제거하고 상태 뱃지만 깔끔하게 표시) -->
                                        <td class="adm-page-centered-nowrap">
                                            <span class="adm-pill <%= statePill %>"><%= stateLabel %></span>
                                        </td>

                                        <!-- 6. 모금현황 -->
                                        <td class="adm-page-nowrap">
                                            <div class="adm-page-request-date"><%= p.getAchievementRate() %>% · <%= nf.format(p.getTotalAmount()) %>원</div>
                                            <div class="adm-page-request-note">서포터 <%= p.getSupporters() %>명 · <%= p.getRemainingDay() > 0 ? "D-" + p.getRemainingDay() + "일" : "마감" %></div>
                                        </td>
                                    </tr>

                                    <!-- 해당 ID 과거 이력 행 (기본 접힘) -->
                                    <% if (hasHistory) {
                                        for (String[] h : pHistList) {
                                            String act = h[2] != null ? h[2].toUpperCase() : "";
                                            String hReqType = act.startsWith("CANCEL") ? "취소" : (act.startsWith("EDIT") ? "수정" : "신규");
                                            String hReqPill = "취소".equals(hReqType) ? "pill-bad" : ("수정".equals(hReqType) ? "pill-purple" : "pill-info");

                                            String hStateLabel = "승인 완료";
                                            String hStatePill = "pill-ok";
                                            if (act.endsWith("_REQ")) {
                                                hStateLabel = "승인 대기";
                                                hStatePill = "pill-warn";
                                            } else if (act.contains("REJECT")) {
                                                hStateLabel = "승인 거부";
                                                hStatePill = "pill-bad";
                                            }
                                            String hBadgeNote = "EDIT_APPLIED".equals(act) ? " (수정완료)" : "";
                                            String hDateOnly = (h[15] != null && h[15].length() >= 10) ? h[15].substring(0, 10) : "";
                                    %>
                                    <tr class="proj-hist-row-<%= p.getId() %> adm-page-history-row" style="display:none;" data-date="<%= esc(hDateOnly) %>" data-dup="true">
                                        <td></td>
                                        <td class="adm-page-history-date"><%= esc(h[15]) %></td>
                                        <td class="adm-page-history-indent">↳ #<%= p.getId() %></td>
                                        <td class="adm-page-history-description"><%= esc(h[5]) %></td>
                                        <td class="adm-page-centered-nowrap"><span class="adm-pill <%= hReqPill %>"><%= hReqType %></span></td>
                                        <td class="adm-page-centered-nowrap">
                                            <span class="adm-pill <%= hStatePill %>"><%= hStateLabel %><%= hBadgeNote %></span>
                                        </td>
                                        <td class="adm-page-history-muted-nowrap">
                                            <%= nf.format(parseLongSafe(h[9])) %>원 · D-<%= h[11] %>일
                                        </td>
                                    </tr>
                                    <% }} %>
                                <% }} %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
        </section>


        <!-- =================================================================
             [1. 업무 > 재무 · 결제] (정산 20/80 + 미달성 환불 + 결제/배송지 + FDS)
             ================================================================= -->
        <section class="adm-section" id="sec-finance">
            <div class="adm-sec-header">
                <h2>💰 재무 · 결제 통합 관리 (수수료 20% · 정산 80%)</h2>
                <div class="adm-page-action-group">
                    <form action="AdminStatusAction.wa" method="post" data-admin-confirm="마감·달성 완료 프로젝트를 일괄 정산 승인할까요?">
                        <input type="hidden" name="cmd" value="AUTO_SETTLE_ALL">
                        <input type="hidden" name="tab" value="finance">
                        <input type="hidden" name="sub" value="fin-1">
                    </form>
                </div>
            </div>
            <div class="adm-sub-tabs">
                <button type="button" class="adm-sub-btn" id="subbtn-fin-1" data-admin-action="sub" data-admin-tab="finance" data-admin-sub="fin-1">정산 승인 · 명세서</button>
                <button type="button" class="adm-sub-btn" id="subbtn-fin-3" data-admin-action="sub" data-admin-tab="finance" data-admin-sub="fin-3">프로젝트별 구매이력</button>
                <button type="button" class="adm-sub-btn" id="subbtn-fin-4" data-admin-action="sub" data-admin-tab="finance" data-admin-sub="fin-4">
                    이상 거래(FDS)
                    <% if (!anomalyOrders.isEmpty()) { %>
                        <span class="adm-pill pill-bad adm-page-duplicate-mark"><%= anomalyOrders.size() %></span>
                    <% } %>
                </button>
            </div>

            <!-- 정산 승인 · 명세서 통합 -->
            <div class="adm-sub-panel" id="sub-fin-1">
                <div class="adm-kpi-grid">
                    <div class="adm-kpi"><div class="adm-kpi-label">전체 정산 대상 펀딩액</div><div class="adm-kpi-val"><%= nf.format(stat.getTotalGmv()) %>원</div></div>
                    <div class="adm-kpi"><div class="adm-kpi-label">플랫폼 수수료 수익 (20%)</div><div class="adm-kpi-val adm-page-fee-value"><%= nf.format(stat.getPlatformFee()) %>원</div></div>
                    <div class="adm-kpi"><div class="adm-kpi-label">메이커 지급 예정·완료액 (80%)</div><div class="adm-kpi-val adm-page-settlement-value"><%= nf.format(stat.getMakerSettlement()) %>원</div></div>
                </div>
                <%@ include file="includes/admin_settlement_list.jspf" %>
            </div>

            <%@ include file="includes/admin_purchase_history.jspf" %>

<!-- 이상 거래(FDS) 모니터링 -->
   <div class="adm-sub-panel" id="sub-fin-4">
    <div class="adm-card">
    	<div class="adm-card-head" style="display:flex; align-items:center; justify-content:space-between; gap:16px; flex-wrap:wrap;">
        <div style="display:flex; align-items:center; gap:14px; flex:1; min-width:320px;">
            <h3 class="adm-card-title" style="white-space:nowrap;">🚨 AI 이상 거래(FDS) 자동 탐지 목록</h3>
            <div style="display:flex; align-items:center; gap:6px; flex:1; max-width:580px;">
                <select id="fds-sort" class="adm-select" style="width:auto; min-width:115px;">
                    <option value="DATE_DESC" selected>최신순</option>
                    <option value="DATE_ASC">오래된순</option>
                    <option value="AMOUNT_DESC">고액결제순</option>
                </select>
                <input type="text" id="fds-search" class="adm-search" style="flex:1;"
                       placeholder="주문번호, 서포터, 프로젝트, 날짜 검색" data-admin-table="tbl-fin-4">
                <button type="button" class="adm-btn adm-btn-dark" style="white-space:nowrap;"
                        data-search-run="fds-search" data-search-table="tbl-fin-4">조회</button>
                <button type="button" class="adm-btn adm-btn-outline" style="white-space:nowrap;"
                        data-search-reset="fds-search" data-search-table="tbl-fin-4">초기화</button>
            </div>
        </div>
        <div style="display:flex; gap:6px; flex-wrap:wrap;">
            <span class="adm-pill pill-bad">1. 50만 원↑ 고액결제</span>
            <span class="adm-pill pill-bad">2. 3건↑ 반복결제</span>
            <span class="adm-pill pill-bad">3. 취소/환불 감지</span>
        </div>
    </div>

    <div style="margin-bottom:10px; font-size:13px; color:#868e96;">
        총 <strong><%= anomalyOrders.size() %></strong>건
    </div>

    <div class="adm-table-wrap">
        <table class="adm-table" id="tbl-fin-4">
            <thead>
                <tr>
                    <th>일시</th>
                    <th>주문번호</th>
                    <th>서포터</th>
                    <th>프로젝트</th>
                    <th>결제금액</th>
                    <th>상태</th>
                    <th>조치</th>
                    <th>위험 태그</th>
                </tr>
            </thead>
            <tbody>
                <% if (anomalyOrders.isEmpty()) { %>
                    <tr><td colspan="8" class="adm-page-no-penalties">현재 이상 거래로 감지된 위험 주문이 없습니다.</td></tr>
                <% } else {
                    Map<String, Integer> fdsTitleToId = new HashMap<String, Integer>();
                    for (ProductDTO fp : allProjects) {
                        if (fp.getTitle() != null) {
                            fdsTitleToId.put(fp.getTitle().trim(), fp.getId());
                        }
                    }
                    for (String[] a : anomalyOrders) {
                        String fdsPaySt = (a.length > 5 && a[5] != null) ? a[5].toUpperCase() : "";
                        boolean isFdsCanceled = "REFUNDED".equals(fdsPaySt) || "CANCELED".equals(fdsPaySt)
                                || "CANCELLED".equals(fdsPaySt) || "CANCEL".equals(fdsPaySt);
                        String fdsStateText = "예약 승인됨";
                        String fdsStatePill = "pill-ok";
                        if (isFdsCanceled) {
                            fdsStateText = "예약 취소됨";
                            fdsStatePill = "pill-bad";
                        } else if ("FAIL".equals(fdsPaySt) || "FAILED".equals(fdsPaySt)) {
                            fdsStateText = "결제 실패";
                            fdsStatePill = "pill-bad";
                        } else if ("FUNDING_FAILED".equals(fdsPaySt)) {
                            fdsStateText = "펀딩 미달성";
                            fdsStatePill = "pill-gray";
                        } else if ("PENDING".equals(fdsPaySt) || "READY".equals(fdsPaySt) || "SCHEDULED".equals(fdsPaySt)) {
                            fdsStateText = "결제 예약";
                            fdsStatePill = "pill-warn";
                        } else if ("PROCESSING".equals(fdsPaySt) || "UNKNOWN".equals(fdsPaySt)) {
                            fdsStateText = "결제 처리 중";
                            fdsStatePill = "pill-warn";
                        }

                        Integer fdsPid = (a[3] != null) ? fdsTitleToId.get(a[3].trim()) : null;
                        String rawTag = (a[7] != null) ? a[7] : "";
                        boolean isHighAmt = rawTag.contains("고액") || parseLongSafe(a[4]) >= 500000L;
                        boolean isRepeat  = rawTag.contains("반복") || rawTag.contains("다빈도");
                        boolean isRefund  = rawTag.contains("취소") || rawTag.contains("환불") || isFdsCanceled;
                %>
                    <tr class="<%= isFdsCanceled ? "fds-row-canceled" : "fds-row-approved" %>"
                        data-fds-date="<%= esc(a[6]) %>"
                        data-fds-order-id="<%= parseIntSafe(a[0]) %>"
                        data-fds-amount="<%= parseLongSafe(a[4]) %>">
                        <td class="adm-page-muted-nowrap"><%= esc(a[6]) %></td>
                        <td><strong>#<%= a[0] %></strong></td>
                        <td><strong><%= esc(a[2]) %></strong> (<%= esc(a[1]) %>)</td>
                        <td>
                            <% if (fdsPid != null) { %>
                                <a href="Detail.wa?id=<%= fdsPid %>" class="adm-page-performance-link"><%= esc(a[3]) %></a>
                            <% } else { %>
                                <%= esc(a[3]) %>
                            <% } %>
                        </td>
                        <td class="adm-page-penalty-value"><%= nf.format(parseLongSafe(a[4])) %>원</td>
                        <td>
                            <span class="adm-pill <%= fdsStatePill %>">
                                <%= fdsStateText %>
                            </span>
                        </td>
                        <td>
                            <div class="adm-page-penalty-actions">
                                <button type="button"
                                        class="adm-btn adm-btn-sm adm-btn-red"
                                        data-fds-modal-open="REFUNDED"
                                        data-order-id="<%= a[0] %>"
                                        data-supporter="<%= esc(a[2]) %> (<%= esc(a[1]) %>)"
                                        data-project="<%= esc(a[3]) %>"
                                        data-amount="<%= nf.format(parseLongSafe(a[4])) %>원"
                                        data-date="<%= esc(a[6]) %>"
                                        data-state="<%= isFdsCanceled ? "예약 취소됨" : "예약 승인됨" %>"
                                        <%= isFdsCanceled ? "disabled title=\"이미 예약 취소된 주문입니다.\"" : "" %>>
                                    결제 예약 취소
                                </button>
                                <button type="button"
                                        class="adm-btn adm-btn-sm adm-btn-green"
                                        data-fds-modal-open="SUCCESS"
                                        data-order-id="<%= a[0] %>"
                                        data-supporter="<%= esc(a[2]) %> (<%= esc(a[1]) %>)"
                                        data-project="<%= esc(a[3]) %>"
                                        data-amount="<%= nf.format(parseLongSafe(a[4])) %>원"
                                        data-date="<%= esc(a[6]) %>"
                                        data-state="<%= isFdsCanceled ? "예약 취소됨" : "예약 승인됨" %>"
                                        <%= !isFdsCanceled ? "disabled title=\"이미 예약 승인된 주문입니다.\"" : "" %>>
                                    결제 예약 승인
                                </button>
                            </div>
                        </td>
                        <td>
                            <div style="display:flex; flex-direction:column; align-items:flex-start; gap:4px;">
                                <% if (isHighAmt) { %><span class="adm-pill pill-bad">1. 고액결제</span><% } %>
                                <% if (isRepeat)  { %><span class="adm-pill pill-bad">2. 반복결제</span><% } %>
                                <% if (isRefund)  { %><span class="adm-pill pill-bad">3. 취소/환불</span><% } %>
                                <% if (!isHighAmt && !isRepeat && !isRefund) { %>
                                    <span class="adm-pill pill-bad"><%= esc(rawTag) %></span>
                                <% } %>
                            </div>
                        </td>
                    </tr>
                <% }} %>
            </tbody>
        </table>
        </div>
    </div>
</div>
        </section>


        <!-- =================================================================
             [2. 관리 > 회원 관리] (쿠폰·포인트·VIP 제거, 서포터·메이커·제재)
             ================================================================= -->
        <section class="adm-section" id="sec-crm">
            <div class="adm-sec-header">
                <h2>👥 회원 및 메이커 관리</h2>
                <% if (canViewWithdrawn) { %>
                    <a href="Admin.wa?mode=exportCsv&target=members" class="adm-btn adm-btn-green"><i class="fa-solid fa-file-excel"></i> 회원 CSV</a>
                <% } %>
            </div>
            <div class="adm-sub-tabs">
                <button type="button" class="adm-sub-btn" id="subbtn-crm-1" data-admin-action="sub" data-admin-tab="crm" data-admin-sub="crm-1">서포터 목록 (<%= memberList.size() %>)</button>
                <button type="button" class="adm-sub-btn" id="subbtn-crm-2" data-admin-action="sub" data-admin-tab="crm" data-admin-sub="crm-2">메이커 현황 (<%= makerList.size() %>)</button>
                <button type="button" class="adm-sub-btn" id="subbtn-crm-4" data-admin-action="sub" data-admin-tab="crm" data-admin-sub="crm-4">악성 유저 제재</button>
                <% if (canViewWithdrawn) { %>
                    <a class="adm-sub-btn" id="subbtn-crm-5" href="Admin.wa?tab=crm&amp;sub=crm-5">탈퇴유저</a>
                <% } %>
            </div>

            <!-- 서포터 목록 -->
            <div class="adm-sub-panel" id="sub-crm-1">
                <div class="adm-card">
                    <div class="adm-card-head" style="display:flex; align-items:center; justify-content:space-between; gap:14px; flex-wrap:wrap; margin-bottom:14px;">
                        <div style="display:flex; align-items:center; gap:14px; flex:1; min-width:300px;">
                            <h3 class="adm-card-title" style="white-space:nowrap;">전체 서포터 목록 (<%= memberList.size() %>명)</h3>
                            	<div style="display:flex; align-items:center; gap:6px; flex:1; max-width:440px;">
                                <input type="search" class="adm-search" id="supporter-search" style="flex:1;"
                                       aria-label="서포터 아이디 또는 이름" placeholder="아이디, 이름 검색" data-admin-table="tbl-crm-1">
                                <button type="button" class="adm-btn adm-btn-dark" style="white-space:nowrap;"
                                        data-search-run="supporter-search" data-search-table="tbl-crm-1">조회</button>
                                <button type="button" class="adm-btn adm-btn-outline" style="white-space:nowrap;"
                                        data-search-reset="supporter-search" data-search-table="tbl-crm-1">초기화</button>
                            </div>
                            </div>
                        <% if (canViewWithdrawn) { %>
                            <a class="adm-btn adm-btn-sm adm-btn-outline" id="withdrawn-search-link" style="white-space:nowrap;" href="Admin.wa?tab=crm&amp;sub=crm-5">탈퇴유저에서 찾기</a>
                        <% } %>
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table" id="tbl-crm-1">
                            <thead><tr><th>아이디</th><th>이름</th><th>상태</th><th>주문건수</th><th>누적 결제액</th><th>가입일</th></tr></thead>
                            <tbody>
                                <% for (String[] m : memberList) {
                                    long spent = parseLongSafe(m[7]);
                                    String stClass = "ACTIVE".equals(m[3]) ? "pill-ok" : "pill-bad";
                                %>
                                    <tr>
                                        <td><strong><%= esc(m[0]) %></strong></td>
                                        <td><%= esc(m[1]) %></td>
                                        <td><span class="adm-pill <%= stClass %>"><%= "ACTIVE".equals(m[3]) ? "정상" : esc(m[3]) %></span></td>
                                        <td><%= m[6] %>건</td>
                                        <td class="adm-page-amount-mint"><%= nf.format(spent) %>원</td>
                                        <td><%= esc(m[8]) %></td>
                                    </tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <!-- 메이커 관리 -->
            <div class="adm-sub-panel" id="sub-crm-2">
                <div class="adm-card">
                    <div class="adm-card-head" style="display:flex; align-items:center; justify-content:space-between; gap:14px; flex-wrap:wrap; margin-bottom:14px;">
                        <div style="display:flex; align-items:center; gap:14px; flex:1; min-width:300px;">
                            <h3 class="adm-card-title" style="white-space:nowrap;">입점 메이커별 성과 현황 (<%= makerList.size() %>팀)</h3>
                            <div style="display:flex; align-items:center; gap:6px; flex:1; max-width:440px;">
                                <input type="search" class="adm-search" id="maker-search" style="flex:1;"
                                       placeholder="메이커명 검색" data-admin-table="tbl-crm-2">
                                <button type="button" class="adm-btn adm-btn-dark" style="white-space:nowrap;"
                                        data-search-run="maker-search" data-search-table="tbl-crm-2">조회</button>
                                <button type="button" class="adm-btn adm-btn-outline" style="white-space:nowrap;"
                                        data-search-reset="maker-search" data-search-table="tbl-crm-2">초기화</button>
                            </div>
                        </div>
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table" id="tbl-crm-2">
                            <thead><tr><th>메이커명</th><th>등록 프로젝트</th><th>누적 모금액</th><th>평균 달성률</th><th>총 서포터</th></tr></thead>
                            <tbody>
                                <% for (String[] mk : makerList) { %>
                                    <tr>
                                        <td><strong><%= esc(mk[0]) %></strong></td>
                                        <td><%= mk[1] %>건</td>
                                        <td class="adm-page-amount-blue"><%= nf.format(parseLongSafe(mk[2])) %>원</td>
                                        <td><span class="adm-pill pill-ok"><%= mk[3] %>%</span></td>
                                        <td><%= nf.format(parseIntSafe(mk[4])) %>명</td>
                                    </tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <!-- 악성 유저 제재 -->
            <div class="adm-sub-panel" id="sub-crm-4">
                <div class="adm-card">
                   <div class="adm-card-head" style="display:flex; align-items:center; justify-content:space-between; gap:14px; flex-wrap:wrap; margin-bottom:14px;">
                        <div style="display:flex; align-items:center; gap:14px; flex:1; min-width:300px;">
                            <h3 class="adm-card-title" style="white-space:nowrap;">회원 계정 상태 제어</h3>
                            <div style="display:flex; align-items:center; gap:6px; flex:1; max-width:440px;">
                                <input type="search" class="adm-search" id="penalty-search" style="flex:1;"
                                       placeholder="아이디, 이름, 상태 검색" data-admin-table="tbl-crm-4">
                                <button type="button" class="adm-btn adm-btn-dark" style="white-space:nowrap;"
                                        data-search-run="penalty-search" data-search-table="tbl-crm-4">조회</button>
                                <button type="button" class="adm-btn adm-btn-outline" style="white-space:nowrap;"
                                        data-search-reset="penalty-search" data-search-table="tbl-crm-4">초기화</button>
                            </div>
                        </div>
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table" id="tbl-crm-4">
                            <thead><tr><th>회원</th><th>현재 상태</th><th>제재 / 해제 조치</th></tr></thead>
                            <tbody>
                                <% for (String[] m : memberList) {
                                    String stPill = "ACTIVE".equals(m[3]) ? "pill-ok" : ("SUSPENDED".equals(m[3]) ? "pill-warn" : "pill-bad");
                                %>
                                    <tr>
                                        <td><strong><%= esc(m[1]) %></strong> (<%= esc(m[0]) %>)</td>
                                        <td><span class="adm-pill <%= stPill %>"><%= esc(m[3]) %></span></td>
                                        <td>
                                            <form action="AdminStatusAction.wa" method="post" class="adm-page-penalty-actions">
                                                <input type="hidden" name="cmd" value="USER_STATUS">
                                                <input type="hidden" name="tab" value="crm">
                                                <input type="hidden" name="sub" value="crm-4">
                                                <input type="hidden" name="userId" value="<%= esc(m[0]) %>">
                                                <button type="submit" name="userStatus" value="ACTIVE" class="adm-btn adm-btn-sm adm-btn-green">정상 해제</button>
                                                <button type="submit" name="userStatus" value="SUSPENDED" class="adm-btn adm-btn-sm adm-btn-amber">7일 정지</button>
                                                <button type="submit" name="userStatus" value="BANNED" class="adm-btn adm-btn-sm adm-btn-red">영구 제재</button>
                                            </form>
                                        </td>
                                    </tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
            <% if (withdrawnPage != null) { %>
            <div class="adm-sub-panel" id="sub-crm-5">
                <div class="adm-card">
                    <div class="adm-card-head" style="display:flex; align-items:center; justify-content:space-between; gap:14px; flex-wrap:wrap; margin-bottom:14px;">
                        <div style="display:flex; align-items:center; gap:14px; flex:1; min-width:300px;">
                            <h3 class="adm-card-title" style="white-space:nowrap;">탈퇴유저 목록</h3>
                            	<form method="get" action="Admin.wa" style="display:flex; align-items:center; gap:6px; flex:1; max-width:440px;">
                                <input type="hidden" name="tab" value="crm">
                                <input type="hidden" name="sub" value="crm-5">
                                <input type="search" name="withdrawnKeyword" class="adm-search" style="flex:1;"
                                       value="<%= esc(withdrawnKeyword) %>" maxlength="100" aria-label="탈퇴유저 아이디 또는 이름" placeholder="아이디, 이름 검색">
                                <button type="submit" class="adm-btn adm-btn-dark" style="white-space:nowrap;">조회</button>
                                <a href="Admin.wa?tab=crm&amp;sub=crm-5" class="adm-btn adm-btn-outline" style="white-space:nowrap;">초기화</a>
                            </form>
                        </div>
                    </div>
                    <% if (withdrawnMembers == null) { %>
                        <p role="alert" class="adm-analytics-error">탈퇴 기록을 조회하지 못했습니다. 다시 검색해 주세요.</p>
                    <% } else if (withdrawnMembers.isEmpty()) { %>
                        <p class="adm-kpi-sub"><%= withdrawnPage == 1 ? (withdrawnKeyword.isEmpty() ? "등록된 탈퇴 기록이 없습니다." : "검색 조건에 맞는 탈퇴 기록이 없습니다.") : "이 페이지에 표시할 탈퇴 기록이 없습니다." %></p>
                    <% } else { %>
                        <div class="adm-table-wrap">
                            <table class="adm-table">
                                <thead><tr><th>아이디</th><th>이름</th><th>권한</th><th>탈퇴일</th></tr></thead>
                                <tbody>
                                    <% for (String[] member : withdrawnMembers) { %>
                                        <tr>
                                            <td><strong><%= esc(member[0]) %></strong></td>
                                            <td><%= esc(member[1] == null || member[1].isBlank() ? "—" : member[1]) %></td>
                                            <td><%= esc(member[2]) %></td>
                                            <td><%= esc(member[3] == null ? "미기록" : member[3]) %></td>
                                        </tr>
                                    <% } %>
                                </tbody>
                            </table>
                        </div>
                    <% } %>
                    <% if (withdrawnMembers != null && (withdrawnPage > 1 || withdrawnHasNext)) { %>
                        <form method="get" action="Admin.wa" class="adm-member-search adm-withdrawn-pages">
                            <input type="hidden" name="tab" value="crm">
                            <input type="hidden" name="sub" value="crm-5">
                            <input type="hidden" name="withdrawnKeyword" value="<%= esc(withdrawnKeyword) %>">
                            <% if (withdrawnPage > 1) { %>
                                <button type="submit" name="withdrawnPage" value="<%= withdrawnPage - 1 %>" class="adm-btn adm-btn-sm adm-btn-outline">이전</button>
                            <% } %>
                            <span><%= withdrawnPage %> 페이지</span>
                            <% if (withdrawnHasNext) { %>
                                <button type="submit" name="withdrawnPage" value="<%= withdrawnPage + 1 %>" class="adm-btn adm-btn-sm adm-btn-outline">다음</button>
                            <% } %>
                        </form>
                    <% } %>
                </div>
            </div>
            <% } %>
        </section>


        <!-- =================================================================
             [2. 관리 > 게시판 관리] (1:1 문의 · 리뷰 · 공지/FAQ · 분쟁)
             ================================================================= -->
        <section class="adm-section" id="sec-cs">
            <div class="adm-sec-header">
                <h2>💬 게시판 · CS 통합 관리</h2>
                <form action="AdminStatusAction.wa" method="post" data-admin-confirm="답변 대기 중인 모든 1:1 문의에 AI 답변을 일괄 등록할까요?">
                    <input type="hidden" name="cmd" value="AUTO_CS_ANSWER_ALL">
                    <input type="hidden" name="tab" value="cs">
                    <input type="hidden" name="sub" value="cs-1">
                </form>
            </div>
            <div class="adm-sub-tabs">
                <button type="button" class="adm-sub-btn" id="subbtn-cs-1" data-admin-action="sub" data-admin-tab="cs" data-admin-sub="cs-1">1:1 문의 (AI 답변)</button>
                <button type="button" class="adm-sub-btn" id="subbtn-cs-2" data-admin-action="sub" data-admin-tab="cs" data-admin-sub="cs-2">리뷰 관리</button>
                <button type="button" class="adm-sub-btn" id="subbtn-cs-3" data-admin-action="sub" data-admin-tab="cs" data-admin-sub="cs-3">공지 · FAQ</button>
                <button type="button" class="adm-sub-btn" id="subbtn-cs-4" data-admin-action="sub" data-admin-tab="cs" data-admin-sub="cs-4">신고</button>
            </div>

            <!-- 1:1 문의 (한 줄 목록 + 클릭 시 답변 모달) -->
            <div class="adm-sub-panel" id="sub-cs-1">
                <div class="adm-card">
                    <div class="adm-card-head" style="display:flex; align-items:center; justify-content:space-between; gap:12px; flex-wrap:wrap; margin-bottom:14px;">
                        <h3 class="adm-card-title" style="white-space:nowrap;">
                            1:1 문의 목록 (<span id="cs-qna-count"><%= qnaLogs.size() %></span>건)
                        </h3>
                        <div style="display:flex; align-items:center; gap:6px; flex:1; max-width:680px; flex-wrap:wrap;">
                            <select id="cs-qna-status" class="adm-select" style="width:auto; min-width:115px;">
                                <option value="">전체 상태</option>
                                <option value="WAITING">답변 미완료</option>
                                <option value="DONE">답변 완료</option>
                            </select>
                            <select id="cs-qna-sort" class="adm-select" style="width:auto; min-width:110px;">
                                <option value="DESC">최신순</option>
                                <option value="ASC">오래된순</option>
                            </select>
                            <input type="text" id="cs-qna-search" class="adm-search" style="flex:1; min-width:160px;"
                                   placeholder="제목, 분류, 작성자 검색">
                            <button type="button" id="cs-qna-run" class="adm-btn adm-btn-dark" style="white-space:nowrap;">조회</button>
                            <button type="button" id="cs-qna-reset" class="adm-btn adm-btn-outline" style="white-space:nowrap;">초기화</button>
                        </div>
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table" id="tbl-cs-1">
                            <thead>
                                <tr>
                                    <th>일시</th>
                                    <th>상태</th>
                                    <th>분류</th>
                                    <th>문의 제목</th>
                                    <th>작성자</th>
                                    <th>관리</th>
                                </tr>
                            </thead>
                            <tbody>
                                <% if (qnaLogs.isEmpty()) { %>
                                    <tr data-empty-row="1"><td colspan="6" class="adm-page-community-empty">접수된 1:1 문의가 없습니다.</td></tr>
                                <% } else { for (String[] q : qnaLogs) {
                                    boolean waiting = "WAITING".equalsIgnoreCase(q[7]);
                                %>
                                    <tr data-cs-id="<%= esc(q[0]) %>"
                                        data-cs-date="<%= esc(q[8]) %>"
                                        data-cs-filter="<%= waiting ? "WAITING" : "DONE" %>">
                                        <td class="adm-page-muted-nowrap"><%= esc(q[8]) %></td>
                                        <td><span class="adm-pill <%= waiting ? "pill-warn" : "pill-ok" %>"><%= waiting ? "답변 대기" : "답변 완료" %></span></td>
                                        <td><span class="adm-pill pill-gray"><%= esc(q[1]) %></span></td>
                                        <td>
                                            <button type="button"
                                                    style="background:none; border:none; padding:0; font:inherit; font-weight:700; color:#212529; cursor:pointer; text-align:left;"
                                                    data-cs-modal-open="QNA"
                                                    data-id="<%= q[0] %>"
                                                    data-qid="<%= q[0] %>"
                                                    data-cat="<%= esc(q[1]) %>"
                                                    data-writer="<%= esc(q[3]) %> (<%= esc(q[2]) %>)"
                                                    data-date="<%= esc(q[8]) %>"
                                                    data-status="<%= waiting ? "답변 대기" : "답변 완료" %>"
                                                    data-title="<%= esc(q[4]) %>"
                                                    data-content="<%= esc(q[5]) %>"
                                                    data-answer="<%= esc(q[6]) %>">
                                                <%= esc(q[4]) %>
                                            </button>
                                        </td>
                                        <td><strong><%= esc(q[3]) %></strong> (<%= esc(q[2]) %>)</td>
                                        <td>
                                            <button type="button"
                                                    class="adm-btn adm-btn-sm <%= waiting ? "adm-btn-blue" : "adm-btn-outline" %>"
                                                    data-cs-modal-open="QNA"
                                                    data-id="<%= q[0] %>"
                                                    data-qid="<%= q[0] %>"
                                                    data-cat="<%= esc(q[1]) %>"
                                                    data-writer="<%= esc(q[3]) %> (<%= esc(q[2]) %>)"
                                                    data-date="<%= esc(q[8]) %>"
                                                    data-status="<%= waiting ? "답변 대기" : "답변 완료" %>"
                                                    data-title="<%= esc(q[4]) %>"
                                                    data-content="<%= esc(q[5]) %>"
                                                    data-answer="<%= esc(q[6]) %>">
                                                <%= waiting ? "답변 작성" : "내용/수정" %>
                                            </button>
                                        </td>
                                    </tr>
                                <% }} %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <!-- 리뷰 관리 (한 줄 목록 + 클릭 시 상세/삭제 모달) -->
            <div class="adm-sub-panel" id="sub-cs-2">
                <div class="adm-card">
                    <div class="adm-card-head" style="display:flex; align-items:center; justify-content:space-between; gap:12px; flex-wrap:wrap; margin-bottom:14px;">
                        <h3 class="adm-card-title" style="white-space:nowrap;">
                            서포터 리뷰 · 댓글 관리 (<span id="cs-review-count"><%= commentLogs.size() %></span>건)
                        </h3>
                        <div style="display:flex; align-items:center; gap:6px; flex:1; max-width:680px; flex-wrap:wrap;">
                            <select id="cs-review-grade" class="adm-select" style="width:auto; min-width:125px;">
                                <option value="">전체 별점</option>
                                <option value="LOW">저평점 (1~2점)</option>
                                <option value="NORMAL">일반 (3~5점)</option>
                            </select>
                            <select id="cs-review-sort" class="adm-select" style="width:auto; min-width:110px;">
                                <option value="DESC">최신순</option>
                                <option value="ASC">오래된순</option>
                            </select>
                            <input type="text" id="cs-review-search" class="adm-search" style="flex:1; min-width:160px;"
                                   placeholder="작성자, 프로젝트, 내용 검색">
                            <button type="button" id="cs-review-run" class="adm-btn adm-btn-dark" style="white-space:nowrap;">조회</button>
                            <button type="button" id="cs-review-reset" class="adm-btn adm-btn-outline" style="white-space:nowrap;">초기화</button>
                        </div>
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table" id="tbl-cs-2">
                            <thead>
                                <tr>
                                    <th>일시</th>
                                    <th>별점</th>
                                    <th>작성자</th>
                                    <th>대상 프로젝트</th>
                                    <th>내용</th>
                                    <th>관리</th>
                                </tr>
                            </thead>
                            <tbody>
                                <% if (commentLogs.isEmpty()) { %>
                                    <tr data-empty-row="1"><td colspan="6" class="adm-page-community-empty">등록된 리뷰가 없습니다.</td></tr>
                                <% } else { for (String[] c : commentLogs) {
                                    int star = parseIntSafe(c[5]);
                                %>
                                    <tr data-cs-id="<%= esc(c[0]) %>"
                                        data-cs-date="<%= esc(c[7]) %>"
                                        data-cs-filter="<%= star <= 2 ? "LOW" : "NORMAL" %>">
                                        <td class="adm-page-muted-nowrap"><%= esc(c[7]) %></td>
                                        <td><span class="adm-pill <%= star <= 2 ? "pill-bad" : "pill-ok" %>">★ <%= star %>점</span></td>
                                        <td><strong><%= esc(c[4]) %></strong> (<%= esc(c[3]) %>)</td>
                                        <td><%= esc(c[2]) %></td>
                                        <td>
                                            <button type="button"
                                                    style="background:none; border:none; padding:0; font:inherit; color:#212529; cursor:pointer; text-align:left;"
                                                    data-review-modal-open
                                                    data-comment-id="<%= c[0] %>"
                                                    data-star="<%= star %>"
                                                    data-writer="<%= esc(c[4]) %> (<%= esc(c[3]) %>)"
                                                    data-project="<%= esc(c[2]) %>"
                                                    data-content="<%= esc(c[6]) %>"
                                                    data-date="<%= esc(c[7]) %>">
                                                <%= esc(c[6]) %>
                                            </button>
                                        </td>
                                        <td>
                                            <button type="button"
                                                    class="adm-btn adm-btn-sm adm-btn-outline"
                                                    data-review-modal-open
                                                    data-comment-id="<%= c[0] %>"
                                                    data-star="<%= star %>"
                                                    data-writer="<%= esc(c[4]) %> (<%= esc(c[3]) %>)"
                                                    data-project="<%= esc(c[2]) %>"
                                                    data-content="<%= esc(c[6]) %>"
                                                    data-date="<%= esc(c[7]) %>">
                                                상세 / 삭제
                                            </button>
                                        </td>
                                    </tr>
                                <% }} %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <!-- 공지 / FAQ -->
            <div class="adm-sub-panel" id="sub-cs-3">
                <div class="adm-card">
                    <div class="adm-card-head"><h3 class="adm-card-title">새 공지사항 · FAQ 등록</h3></div>
                    <form action="AdminStatusAction.wa" method="post">
                        <input type="hidden" name="cmd" value="NOTICE_ADD">
                        <input type="hidden" name="tab" value="cs">
                        <input type="hidden" name="sub" value="cs-3">
                        <div class="adm-form-grid adm-page-form-grid-wide">
                            <div>
                                <select name="noticeType" class="adm-select">
                                    <option value="NOTICE">공지사항</option>
                                    <option value="FAQ">자주 묻는 질문 (FAQ)</option>
                                </select>
                            </div>
                            <div class="adm-page-form-span">
                                <input type="text" name="title" class="adm-input" placeholder="공지 또는 FAQ 제목을 입력하세요" required>
                            </div>
                            <div>
                                <label class="adm-page-form-label"><input type="checkbox" name="isPinned" value="1"> 상단 고정</label>
                            </div>
                        </div>
                        <textarea name="content" class="adm-textarea" placeholder="상세 내용을 입력하세요" required></textarea>
                        <div class="adm-page-form-actions">
                            <button type="submit" class="adm-btn adm-btn-blue">공지/FAQ 등록</button>
                        </div>
                    </form>
                </div>
					<div class="adm-card">
                    <div class="adm-card-head" style="display:flex; align-items:center; justify-content:space-between; gap:12px; flex-wrap:wrap; margin-bottom:14px;">
                        <h3 class="adm-card-title" style="white-space:nowrap;">
                            등록된 공지 · FAQ 목록 (<span id="cs-notice-count"><%= noticeList.size() %></span>건)
                        </h3>
                        <div style="display:flex; align-items:center; gap:6px; flex:1; max-width:660px; flex-wrap:wrap;">
                            <select id="cs-notice-type" class="adm-select" style="width:auto; min-width:110px;">
                                <option value="">전체 구분</option>
                                <option value="NOTICE">공지사항</option>
                                <option value="FAQ">FAQ</option>
                            </select>
                            <select id="cs-notice-sort" class="adm-select" style="width:auto; min-width:110px;">
                                <option value="DESC">최신순</option>
                                <option value="ASC">오래된순</option>
                            </select>
                            <input type="text" id="cs-notice-search" class="adm-search" style="flex:1; min-width:160px;"
                                   placeholder="제목, 내용 검색">
                            <button type="button" id="cs-notice-run" class="adm-btn adm-btn-dark" style="white-space:nowrap;">조회</button>
                            <button type="button" id="cs-notice-reset" class="adm-btn adm-btn-outline" style="white-space:nowrap;">초기화</button>
                        </div>
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table" id="tbl-cs-3">
                            <thead><tr><th>등록일</th><th>구분</th><th>제목 / 내용</th><th>관리</th></tr></thead>
                            <tbody>
                                <% if (noticeList.isEmpty()) { %>
                                    <tr data-empty-row="1"><td colspan="4" class="adm-page-community-empty">등록된 공지 · FAQ가 없습니다.</td></tr>
                                <% } else { for (String[] n : noticeList) { %>
                                    <tr data-notice-id="<%= esc(n[0]) %>"
                                        data-notice-type="<%= esc(n[1]) %>"
                                        data-notice-date="<%= esc(n[5]) %>">
                                        <td class="adm-page-muted-nowrap"><%= esc(n[5]) %></td>
                                        <td>
                                            <span class="adm-pill <%= "NOTICE".equals(n[1]) ? "pill-info" : "pill-purple" %>"><%= esc(n[1]) %></span>
                                            <% if ("1".equals(n[4])) { %><span class="adm-pill pill-warn">고정</span><% } %>
                                        </td>
                                        <td>
                                            <a href="Support.wa?tab=<%= "FAQ".equalsIgnoreCase(n[1]) ? "faq" : "notice" %>&amp;noticeId=<%= esc(n[0]) %>"
                                               class="adm-page-performance-link" style="font-weight:700;">
                                                <%= esc(n[2]) %>
                                            </a>
                                            <div class="adm-page-comment-meta"><%= esc(n[3]) %></div>
                                        </td>
                                        <td>
                                            <form action="AdminStatusAction.wa" method="post" data-admin-confirm="삭제할까요?">
                                                <input type="hidden" name="cmd" value="NOTICE_DELETE">
                                                <input type="hidden" name="tab" value="cs">
                                                <input type="hidden" name="sub" value="cs-3">
                                                <input type="hidden" name="noticeId" value="<%= n[0] %>">
                                                <button type="submit" class="adm-btn adm-btn-sm adm-btn-red">삭제</button>
                                            </form>
                                        </td>
                                    </tr>
                                <% }} %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <!-- 신고 관리 (분쟁 조정 제거, 한 줄 목록 + 클릭 시 답변 모달) -->
            <div class="adm-sub-panel" id="sub-cs-4">
                <div class="adm-card">
                    <div class="adm-card-head" style="display:flex; align-items:center; justify-content:space-between; gap:12px; flex-wrap:wrap; margin-bottom:14px;">
                        <h3 class="adm-card-title" style="white-space:nowrap;">
                            🚨 신고 접수 · 답변 관리 (<span id="cs-report-count"><%= reportLogs.size() %></span>건)
                        </h3>
                        <div style="display:flex; align-items:center; gap:6px; flex:1; max-width:680px; flex-wrap:wrap;">
                            <select id="cs-report-status" class="adm-select" style="width:auto; min-width:115px;">
                                <option value="">전체 상태</option>
                                <option value="WAITING">답변 미완료</option>
                                <option value="DONE">답변 완료</option>
                            </select>
                            <select id="cs-report-sort" class="adm-select" style="width:auto; min-width:110px;">
                                <option value="DESC">최신순</option>
                                <option value="ASC">오래된순</option>
                            </select>
                            <input type="text" id="cs-report-search" class="adm-search" style="flex:1; min-width:160px;"
                                   placeholder="유형, 제목, 신고자 검색">
                            <button type="button" id="cs-report-run" class="adm-btn adm-btn-dark" style="white-space:nowrap;">조회</button>
                            <button type="button" id="cs-report-reset" class="adm-btn adm-btn-outline" style="white-space:nowrap;">초기화</button>
                        </div>
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table" id="tbl-cs-4">
                            <thead>
                                <tr>
                                    <th>일시</th>
                                    <th>상태</th>
                                    <th>유형</th>
                                    <th>신고 제목</th>
                                    <th>신고자</th>
                                    <th>관리</th>
                                </tr>
                            </thead>
                            <tbody>
                                <% if (reportLogs.isEmpty()) { %>
                                    <tr data-empty-row="1"><td colspan="6" class="adm-page-inquiry-empty">접수된 신고 내역이 없습니다.</td></tr>
                                <% } else { for (String[] r : reportLogs) {
                                    boolean rWaiting = "WAITING".equalsIgnoreCase(r[7]);
                                %>
                                    <tr data-cs-id="<%= esc(r[0]) %>"
                                        data-cs-date="<%= esc(r[8]) %>"
                                        data-cs-filter="<%= rWaiting ? "WAITING" : "DONE" %>">
                                        <td class="adm-page-muted-nowrap"><%= esc(r[8]) %></td>
                                        <td><span class="adm-pill <%= rWaiting ? "pill-warn" : "pill-ok" %>"><%= rWaiting ? "답변 대기" : "답변 완료" %></span></td>
                                        <td><span class="adm-pill pill-bad"><%= esc(r[1]) %></span></td>
                                        <td>
                                            <button type="button"
                                                    style="background:none; border:none; padding:0; font:inherit; font-weight:700; color:#212529; cursor:pointer; text-align:left;"
                                                    data-cs-modal-open="REPORT"
                                                    data-id="<%= r[0] %>"
                                                    data-qid="rep-<%= r[0] %>"
                                                    data-cat="<%= esc(r[1]) %>"
                                                    data-writer="<%= esc(r[3]) %> (<%= esc(r[2]) %>)"
                                                    data-date="<%= esc(r[8]) %>"
                                                    data-status="<%= rWaiting ? "답변 대기" : "답변 완료" %>"
                                                    data-title="<%= esc(r[4]) %>"
                                                    data-content="<%= esc(r[5]) %>"
                                                    data-answer="<%= esc(r[6]) %>">
                                                <%= esc(r[4]) %>
                                            </button>
                                        </td>
                                        <td><strong><%= esc(r[3]) %></strong> (<%= esc(r[2]) %>)</td>
                                        <td>
                                            <button type="button"
                                                    class="adm-btn adm-btn-sm <%= rWaiting ? "adm-btn-blue" : "adm-btn-outline" %>"
                                                    data-cs-modal-open="REPORT"
                                                    data-id="<%= r[0] %>"
                                                    data-qid="rep-<%= r[0] %>"
                                                    data-cat="<%= esc(r[1]) %>"
                                                    data-writer="<%= esc(r[3]) %> (<%= esc(r[2]) %>)"
                                                    data-date="<%= esc(r[8]) %>"
                                                    data-status="<%= rWaiting ? "답변 대기" : "답변 완료" %>"
                                                    data-title="<%= esc(r[4]) %>"
                                                    data-content="<%= esc(r[5]) %>"
                                                    data-answer="<%= esc(r[6]) %>">
                                                <%= rWaiting ? "답변 작성" : "내용/수정" %>
                                            </button>
                                        </td>
                                    </tr>
                                <% }} %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
	</section>

        <!-- =================================================================
             [3. 분석 > 종합 브리핑 · 통계] 핵심 성과 · 차트 3종 · 상세 성과
             ================================================================= -->
        <section class="adm-section" id="sec-dashboard">
            <div class="adm-sec-header">
                <div><h2>종합 브리핑 및 핵심 통계</h2><p class="adm-dashboard-subtitle">플랫폼 성과와 현재 운영 상태를 확인합니다.</p></div>
                <button type="button" class="adm-btn adm-btn-outline" data-admin-action="reload">새로고침</button>
            </div>
            <div class="adm-sub-tabs">
                <button type="button" class="adm-sub-btn" id="subbtn-dash-1" data-admin-action="sub" data-admin-tab="dashboard" data-admin-sub="dash-1">종합 현황 · 운영 브리핑</button>
                <button type="button" class="adm-sub-btn" id="subbtn-dash-2" data-admin-action="sub" data-admin-tab="dashboard" data-admin-sub="dash-2">실적</button>
                <button type="button" class="adm-sub-btn" id="subbtn-dash-3" data-admin-action="sub" data-admin-tab="dashboard" data-admin-sub="dash-3">프로젝트별 성과</button>
            </div>

            <!-- 종합 현황 · 운영 브리핑 -->
            <div class="adm-sub-panel" id="sub-dash-1">
                <div class="adm-dash-top-row">
                    <!-- [좌측] 지금 바로 확인할 업무 (위: 1-1~1-3 / 아래: 2-1~2-2) -->
                    <%
                        int urgentTotal = overview != null
                            ? (overview.getBillingUnknown() + overview.getEditRequests() + overview.getCancelRequests() + overview.getWaitingQnaCount())
                            : 0;
                        boolean needsAttention = urgentTotal > 0;
                    %>
                    <div class="adm-card adm-urgent-card" style="border-left:4px solid <%= needsAttention ? "#fa5252" : "#12b886" %>;">
                        <div class="adm-card-head" style="margin-bottom:10px;">
                            <div>
                                <h3 class="adm-card-title">🚨 지금 바로 확인할 업무</h3>
                            </div>
                            <span class="adm-pill <%= needsAttention ? "pill-bad" : "pill-ok" %>">
                                <%= needsAttention ? ("확인 필요 " + urgentTotal + "건") : "모두 정상 (0건)" %>
                            </span>
                        </div>

                        <% if (overview == null) { %>
                            <p class="adm-kpi-sub">현황 데이터를 불러오지 못했습니다.</p>
                        <% } else { %>
                        <div class="adm-urgent-sections">
                            <!-- 상단 그룹: 1. 업무-->
                            <div class="adm-urgent-group">
                                <div class="adm-urgent-group-title">1. 업무</div>
                                <div class="adm-urgent-grid">
                                    <div class="adm-urgent-item" style="background:<%= stat.getPendingProjects() > 0 ? "#fff9db" : "#f8f9fa" %>; border-color:<%= stat.getPendingProjects() > 0 ? "#ffec99" : "#e9ecef" %>;">
                                        <div class="adm-urgent-item-left">
                                            <span class="adm-urgent-label">프로젝트 등록신청</span>
                                            <span class="adm-urgent-val" style="color:<%= stat.getPendingProjects() > 0 ? "#e67700" : "#212529" %>;"><%= nf.format(stat.getPendingProjects()) %>건</span>
                                        </div>
                                        <a class="adm-btn adm-btn-sm adm-btn-outline" href="Admin.wa?tab=projects&sub=proj-1&filter=PENDING">확인</a>
                                    </div>

                                    <div class="adm-urgent-item" style="background:<%= overview.getEditRequests() > 0 ? "#fff9db" : "#f8f9fa" %>; border-color:<%= overview.getEditRequests() > 0 ? "#ffec99" : "#e9ecef" %>;">
                                        <div class="adm-urgent-item-left">
                                            <span class="adm-urgent-label">프로젝트 수정신청</span>
                                            <span class="adm-urgent-val" style="color:<%= overview.getEditRequests() > 0 ? "#e67700" : "#212529" %>;"><%= nf.format(overview.getEditRequests()) %>건</span>
                                            <span class="adm-urgent-sub">영향 주문 <%= overview.getAffectedEditRequests() %>건</span>
                                        </div>
                                        <a class="adm-btn adm-btn-sm adm-btn-outline" href="Admin.wa?tab=projects&sub=proj-1&filter=EDIT_REQ">확인</a>
                                    </div>

                                    <div class="adm-urgent-item" style="background:<%= overview.getCancelRequests() > 0 ? "#fff5f5" : "#f8f9fa" %>; border-color:<%= overview.getCancelRequests() > 0 ? "#ffc9c9" : "#e9ecef" %>;">
                                        <div class="adm-urgent-item-left">
                                            <span class="adm-urgent-label">프로젝트 삭제신청</span>
                                            <span class="adm-urgent-val" style="color:<%= overview.getCancelRequests() > 0 ? "#e03131" : "#212529" %>;"><%= nf.format(overview.getCancelRequests()) %>건</span>
                                            <span class="adm-urgent-sub">영향 주문 <%= overview.getAffectedCancelRequests() %>건</span>
                                        </div>
                                        <a class="adm-btn adm-btn-sm adm-btn-outline" href="Admin.wa?tab=projects&sub=proj-1&filter=CANCEL_REQ">확인</a>
                                    </div>
                                </div>
                            </div>

                            <!-- 하단 그룹: 2. 관리-->
                            <div class="adm-urgent-group">
                                <div class="adm-urgent-group-title">2. 관리</div>
                                <div class="adm-urgent-grid adm-urgent-grid-manage">
                                    <div class="adm-urgent-item" style="background:<%= overview.getBillingUnknown() > 0 ? "#fff5f5" : "#f8f9fa" %>; border-color:<%= overview.getBillingUnknown() > 0 ? "#ffc9c9" : "#e9ecef" %>;">
                                        <div class="adm-urgent-item-left">
                                            <span class="adm-urgent-label">결제 결과 미확인</span>
                                            <span class="adm-urgent-val" style="color:<%= overview.getBillingUnknown() > 0 ? "#e03131" : "#212529" %>;"><%= nf.format(overview.getBillingUnknown()) %>건</span>
                                        </div>
                                        <button type="button" class="adm-btn adm-btn-sm adm-btn-outline" data-admin-action="finance-filter" data-admin-finance-filter="확인 필요">확인</button>
                                    </div>

                                    <div class="adm-urgent-item" style="background:<%= overview.getWaitingQnaCount() > 0 ? "#e7f5ff" : "#f8f9fa" %>; border-color:<%= overview.getWaitingQnaCount() > 0 ? "#a5d8ff" : "#e9ecef" %>;">
                                        <div class="adm-urgent-item-left">
                                            <span class="adm-urgent-label">미답변 고객 문의</span>
                                            <span class="adm-urgent-val" style="color:<%= overview.getWaitingQnaCount() > 0 ? "#1971c2" : "#212529" %>;"><%= nf.format(overview.getWaitingQnaCount()) %>건</span>
                                        </div>
                                        <button type="button" class="adm-btn adm-btn-sm adm-btn-outline" data-admin-action="tab" data-admin-tab="cs" data-admin-sub="cs-1">답변</button>
                                    </div>
                                </div>
                            </div>
                        </div>
                        <% } %>
                    </div>
                    <%
                        int overviewAutoCount = 0, overviewAutoOn = 0;
                        for (Map.Entry<String, String[]> entry : autoConfigs.entrySet()) {
                            if ("GEMINI_API_KEY".equals(entry.getKey()) || "AUTO_VIP_REWARD".equals(entry.getKey()) || "ALERT_EMAIL".equals(entry.getKey())) continue;
                            overviewAutoCount++;
                            if ("ON".equalsIgnoreCase(entry.getValue()[0])) overviewAutoOn++;
                        }
                    %>
                    <div class="adm-card">
                        <div class="adm-card-head" style="margin-bottom:12px;">
                            <h3 class="adm-card-title">⚡ 자동화 오토파일럿 설정 상태</h3>
                            <span class="adm-pill pill-info"><%= overviewAutoCount > 0 ? "ON " + overviewAutoOn + " / " + overviewAutoCount + "개" : "없음" %></span>
                        </div>
                        <div class="adm-autopilot-grid">
                            <% for (Map.Entry<String, String[]> entry : autoConfigs.entrySet()) {
                                String key = entry.getKey();
                                if ("GEMINI_API_KEY".equals(key) || "AUTO_VIP_REWARD".equals(key) || "ALERT_EMAIL".equals(key)) continue;
                                String val = entry.getValue()[0];
                                String label = entry.getValue()[1];
                                String desc = entry.getValue()[2];
                                boolean on = "ON".equalsIgnoreCase(val);

                                String shortDesc = desc;
                                if (label.contains("심사")) shortDesc = "85점↑ 신규 자동 승인";
                                else if (label.contains("문의")) shortDesc = "미답변 초안 자동 작성";
                                else if (label.contains("FDS") || label.contains("이상")) shortDesc = "고액·반복 결제 위험 탐지";
                                else if (label.contains("환불")) shortDesc = "미달성 마감 자동 환불";
                                else if (label.contains("정산")) shortDesc = "달성 마감 20/80 정산";
                            %>
                                <div class="adm-switch-card adm-autopilot-item <%= on ? "is-on" : "" %>">
                                    <div class="adm-autopilot-info">
                                        <div class="adm-switch-title"><%= esc(label) %></div>
                                        <div class="adm-switch-desc"><%= esc(shortDesc) %></div>
                                    </div>
                                    <form action="AdminStatusAction.wa" method="post" class="adm-autopilot-form">
                                        <input type="hidden" name="cmd" value="TOGGLE_AUTO">
                                        <input type="hidden" name="tab" value="dashboard">
                                        <input type="hidden" name="sub" value="dash-1">
                                        <input type="hidden" name="configKey" value="<%= esc(key) %>">
                                        <input type="hidden" name="configVal" value="<%= on ? "OFF" : "ON" %>">
                                        <button type="submit"
                                                class="adm-circle-toggle <%= on ? "is-on" : "is-off" %>"
                                                title="<%= on ? "자동 ON (클릭 시 OFF)" : "수동 OFF (클릭 시 ON)" %>">
                                            <%= on ? "ON" : "OFF" %>
                                        </button>
                                    </form>
                                </div>
                            <% } %>
                        </div>
                    </div>
                </div>

                <!-- 1. AI 검색 & 오늘의 운영 브리핑 -->
                <div class="adm-card" style="border:1px solid #d0ebff; background:#f8fbff;">
                    <div class="adm-card-head" style="margin-bottom:10px;">
                        <h3 class="adm-card-title">🤖 오늘의 운영 브리핑 · AI 검색</h3>
                        <span class="adm-pill <%= overview != null ? "pill-ok" : "pill-warn" %>"><%= overview != null ? "DB 실시간 연동" : "조회 실패" %></span>
                    </div>
                    <div style="display:flex; align-items:center; gap:8px; flex-wrap:wrap;">
                        <input type="text" id="dashAiSearchInput" class="adm-input" style="flex:1; min-width:240px; background:#fff;"
                               placeholder="운영 현황을 질문하거나, 빈칸으로 [AI 검색]을 눌러 오늘의 브리핑을 확인하세요 (예: 오늘 결제액 얼마야?)">
                        <button type="button" id="dashAiSearchBtn" class="adm-btn adm-btn-purple" style="white-space:nowrap;">
                            <i class="fa-solid fa-wand-magic-sparkles"></i> AI 검색
                        </button>
                        <button type="button" id="dashAiResetBtn" class="adm-btn adm-btn-outline" style="white-space:nowrap; display:none;">
                            닫기
                        </button>
                    </div>

                    <div id="dashAiAnswerWrap" style="display:none; margin-top:14px; padding:14px 16px; background:#fff; border:1px solid #dee2e6; border-radius:10px;">
                        <div style="font-size:13px; font-weight:700; color:#5f3dc4; margin-bottom:8px;" id="dashAiAnswerTitle">🤖 AI 응답</div>
                        <div id="dashAiAnswerBody" style="font-size:14px; line-height:1.6; color:#212529; white-space:pre-wrap;"></div>
                    </div>

                    <div id="dashBriefingWrap" style="display:none; margin-top:14px; padding:14px 16px; background:#fff; border:1px solid #dee2e6; border-radius:10px;">
                        <div style="font-size:13px; font-weight:700; color:#0b7285; margin-bottom:8px;">📋 오늘의 운영 브리핑 요약</div>
                        <ul class="adm-brief-list" id="aiBriefingList" style="margin:0;">
                            <% if (aiBriefing.isEmpty()) { %><li>표시할 브리핑이 없습니다.</li><% } %>
                            <% for (String line : aiBriefing) { %>
                                <li><%= esc(line) %></li>
                            <% } %>
                        </ul>
                    </div>
                </div>

                <% if (overview == null) { %>
                    <div class="adm-card adm-analytics-error" role="alert">
                        <h3 class="adm-card-title">종합 현황 집계 실패</h3>
                        <p>데이터를 조회하지 못했습니다. 새로고침 후 다시 확인해 주세요.</p>
                    </div>
                <% } else { %>

                    <!-- 2. 프로젝트 진행 현황 그래프 -->
                    <article class="adm-card adm-chart-card" data-admin-chart="projects">
                        <div class="adm-card-head">
                            <h3 class="adm-card-title">📊 프로젝트 진행 현황</h3>
                            <div class="adm-chart-actions">
                                <span class="adm-pill pill-info">현재 상태 기준</span>
                                <button type="button" class="adm-btn adm-btn-sm adm-btn-outline" data-chart-expand="projects" disabled>
                                    <i class="fa-solid fa-expand"></i> 확대
                                </button>
                            </div>
                        </div>
                        <p class="adm-chart-message" data-chart-message role="status">차트를 불러오는 중입니다.</p>
                        <div class="adm-chart-viewport" data-chart-viewport hidden>
                            <div class="adm-chart-canvas" data-chart-canvas>
                                <canvas role="img" aria-label="현재 진행 단계별 프로젝트 수"></canvas>
                            </div>
                        </div>
                    </article>
                    <!-- 3. [2순위] 핵심 성과 (신청 → 결제 → 수수료/정산 인과 흐름) -->
                    <div class="adm-card">
                        <div class="adm-card-head" style="margin-bottom:14px;">
                            <div>
                                <h3 class="adm-card-title">💰 핵심 성과 요약 (매출 · 정산 흐름)</h3>
                                <span style="font-size:12px; color:#868e96;">신청된 펀딩이 결제로 확정되고 플랫폼 수익(20%)과 메이커 정산(80%)으로 나뉘는 결과입니다.</span>
                            </div>
                            <div style="display:flex; align-items:center; gap:8px;">
                                <span class="adm-kpi-sub" style="margin:0;">기준: <%= esc(overview.getAggregatedAt()) %></span>
                                <button type="button" class="adm-btn adm-btn-sm adm-btn-outline" data-admin-action="sub" data-admin-tab="dashboard" data-admin-sub="dash-2">실적 자세히 보기</button>
                            </div>
                        </div>

                        <!-- 매출 인과 흐름 바 -->
                        <div style="display:flex; align-items:stretch; gap:10px; flex-wrap:wrap; margin-bottom:12px;">
                            <div style="flex:1; min-width:190px; padding:14px 16px; border-radius:12px; background:#f8f9fa; border:1px solid #e9ecef;">
                                <div style="font-size:12px; font-weight:700; color:#495057;">① 유효 펀딩 신청액</div>
                                <div style="font-size:22px; font-weight:800; color:#212529; margin:4px 0;"><%= nf.format(overview.getApplicationAmount()) %>원</div>
                                <div style="font-size:12px; color:#868e96;">취소·환불 제외 유효 주문 <strong><%= nf.format(overview.getApplicationOrders()) %>건</strong></div>
                            </div>

                            <div style="display:flex; align-items:center; color:#adb5bd; font-weight:800; font-size:18px;">→</div>

                            <div style="flex:1; min-width:190px; padding:14px 16px; border-radius:12px; background:#ebfbee; border:1px solid #b2f2bb;">
                                <div style="font-size:12px; font-weight:700; color:#2b8a3e;">② 실제 결제 성공액</div>
                                <div style="font-size:22px; font-weight:800; color:#2b8a3e; margin:4px 0;"><%= nf.format(overview.getPaymentAmount()) %>원</div>
                                <div style="font-size:12px; color:#2f9e44;">전체 <%= nf.format(overview.getTotalOrders()) %>건 중 정상 결제 <strong><%= nf.format(overview.getSuccessfulOrders()) %>건</strong></div>
                            </div>

                            <div style="display:flex; align-items:center; color:#adb5bd; font-weight:800; font-size:18px;">→</div>

                            <div style="flex:1.25; min-width:230px; padding:14px 16px; border-radius:12px; background:#e7f5ff; border:1px solid #a5d8ff;">
                                <div style="font-size:12px; font-weight:700; color:#1864ab;">③ 수익 배분 (수수료 20% / 정산 80%)</div>
                                <div style="display:flex; align-items:baseline; justify-content:space-between; gap:10px; margin:4px 0;">
                                    <span style="font-size:22px; font-weight:800; color:#1864ab;"><%= nf.format(overview.getPlatformFee()) %>원</span>
                                    <span style="font-size:12px; font-weight:700; color:#495057;">정산액 <%= nf.format(overview.getMakerSettlement()) %>원</span>
                                </div>
                                <div style="font-size:12px; color:#1971c2;">결제 성공액 기준 자동 산정</div>
                            </div>
                        </div>

                        <!-- 핵심 비율 요약 (성공률 + 조회 대비 결제율) -->
                        <div style="display:grid; grid-template-columns:repeat(2, minmax(0, 1fr)); gap:10px; padding-top:10px; border-top:1px dashed #dee2e6;">
                            <div style="display:flex; align-items:center; justify-content:space-between; padding:10px 14px; background:#f8f9fa; border-radius:8px;">
                                <div>
                                    <span style="font-size:12px; font-weight:700; color:#495057;">🎯 펀딩 성공률</span>
                                    <span style="font-size:12px; color:#868e96; margin-left:6px;">(마감 판정 중 성공 <%= nf.format(overview.getSuccessfulProjects()) %>건 / 실패 <%= nf.format(overview.getFailedProjects()) %>건)</span>
                                </div>
                                <strong style="font-size:17px; color:#0b7285;"><%= overview.getDecidedProjects() > 0 ? String.format(Locale.KOREA, "%.1f%%", overview.getFundingSuccessRate()) : "—" %></strong>
                            </div>
                            <div style="display:flex; align-items:center; justify-content:space-between; padding:10px 14px; background:#f8f9fa; border-radius:8px;">
                                <div>
                                    <span style="font-size:12px; font-weight:700; color:#495057;">👀 조회 대비 결제 비율</span>
                                    <span style="font-size:12px; color:#868e96; margin-left:6px;">(상세페이지 조회 <%= nf.format(overview.getViews()) %>회 기준)</span>
                                </div>
                                <strong style="font-size:17px; color:#364fc7;"><%= overview.getPaymentViewRatio() == null ? "—" : String.format(Locale.KOREA, "%.2f%%", overview.getPaymentViewRatio()) %></strong>
                            </div>
                        </div>
                    </div>

                    <!-- 4. [3순위] 운영 흐름 파이프라인 (심사 → 모집 → 결제 → 정산) -->
                    <div class="adm-card">
                        <div class="adm-card-head" style="margin-bottom:14px;">
                            <div>
                                <h3 class="adm-card-title">📌 프로젝트 운영 파이프라인</h3>
                                <span style="font-size:12px; color:#868e96;">프로젝트가 심사부터 최종 정산까지 어느 단계에 머물러 있는지 보여줍니다.</span>
                            </div>
                        </div>
                        <div style="display:flex; align-items:stretch; gap:8px; flex-wrap:wrap;">
                            <div style="flex:1; min-width:170px; padding:12px 14px; border-radius:10px; background:#fff; border:1px solid #dee2e6;">
                                <div style="font-size:12px; font-weight:700; color:#e67700;">01. 심사 대기</div>
                                <div style="font-size:20px; font-weight:800; margin:4px 0;"><%= nf.format(overview.getPendingProjects() + overview.getEditRequests()) %>건</div>
                                <div style="font-size:12px; color:#868e96;">
                                    신규 <a href="Admin.wa?tab=projects&sub=proj-1&filter=PENDING" style="font-weight:700;"><%= overview.getPendingProjects() %>건</a> ·
                                    수정 <a href="Admin.wa?tab=projects&sub=proj-1&filter=EDIT_REQ" style="font-weight:700;"><%= overview.getEditRequests() %>건</a>
                                </div>
                            </div>

                            <div style="display:flex; align-items:center; color:#adb5bd; font-weight:800;">→</div>

                            <div style="flex:1; min-width:170px; padding:12px 14px; border-radius:10px; background:#fff; border:1px solid #dee2e6;">
                                <div style="font-size:12px; font-weight:700; color:#2b8a3e;">02. 모집 진행</div>
                                <div style="font-size:20px; font-weight:800; margin:4px 0;"><%= nf.format(overview.getRecruitingProjects()) %>건</div>
                                <div style="font-size:12px; color:#868e96;">마감 판정 대기 <%= nf.format(overview.getAwaitingClosure()) %>건</div>
                            </div>

                            <div style="display:flex; align-items:center; color:#adb5bd; font-weight:800;">→</div>

                            <div style="flex:1; min-width:170px; padding:12px 14px; border-radius:10px; background:#fff; border:1px solid #dee2e6;">
                                <div style="font-size:12px; font-weight:700; color:#1971c2;">03. 결제 처리</div>
                                <div style="font-size:20px; font-weight:800; margin:4px 0;"><%= nf.format(overview.getBillingPending() + overview.getBillingProcessing()) %>건</div>
                                <div style="font-size:12px; color:#868e96; margin-bottom:6px;">대기 <%= overview.getBillingPending() %>건 · 처리 중 <%= overview.getBillingProcessing() %>건</div>
                                <div style="display:flex; gap:4px;">
                                    <button type="button" class="adm-btn adm-btn-sm adm-btn-outline" data-admin-action="finance-filter" data-admin-finance-filter="결제 예약">예약</button>
                                    <button type="button" class="adm-btn adm-btn-sm adm-btn-outline" data-admin-action="finance-filter" data-admin-finance-filter="청구 중">청구 중</button>
                                </div>
                            </div>

                            <div style="display:flex; align-items:center; color:#adb5bd; font-weight:800;">→</div>

                            <div style="flex:1; min-width:170px; padding:12px 14px; border-radius:10px; background:#fff; border:1px solid #dee2e6;">
                                <div style="font-size:12px; font-weight:700; color:#5f3dc4;">04. 정산 검토 대기</div>
                                <div style="font-size:20px; font-weight:800; margin:4px 0;"><%= nf.format(overview.getSettlementReviewProjects()) %>건</div>
                                <div style="font-size:12px; color:#868e96; margin-bottom:6px;">성공 마감 · 정상 결제</div>
                                <button type="button" class="adm-btn adm-btn-sm adm-btn-outline" data-admin-action="tab" data-admin-tab="finance" data-admin-sub="fin-1">정산 확인</button>
                            </div>
                        </div>
                    </div>

                    <!-- 5. [4순위] 참고 지표 및 리스크 신호 (접기 제거, 상시 노출) -->
                    <div class="adm-card">
                        <div class="adm-card-head" style="margin-bottom:12px;">
                            <div>
                                <h3 class="adm-card-title">🔍 참고 지표 및 리스크 신호</h3>
                                <span style="font-size:12px; color:#868e96;">이상 거래, 불만 리뷰, 환불 규모를 상시 모니터링합니다.</span>
                            </div>
                        </div>
                        <div style="display:grid; grid-template-columns:repeat(3, minmax(0, 1fr)); gap:10px;">
                            <div style="display:flex; align-items:center; justify-content:space-between; padding:12px 14px; border-radius:10px; background:#f8f9fa; border:1px solid #e9ecef;">
                                <div>
                                    <div style="font-size:12px; font-weight:600; color:#495057;">이상거래 감지 주문 (FDS)</div>
                                    <div style="font-size:19px; font-weight:800; margin:2px 0;"><%= nf.format(overview.getAnomalySignals()) %>건</div>
                                    <div style="font-size:11px; color:#868e96;">고액 · 반복 · 취소 감지</div>
                                </div>
                                <button type="button" class="adm-btn adm-btn-sm adm-btn-outline" data-admin-action="tab" data-admin-tab="finance" data-admin-sub="fin-4">FDS 목록</button>
                            </div>

                            <div style="display:flex; align-items:center; justify-content:space-between; padding:12px 14px; border-radius:10px; background:#f8f9fa; border:1px solid #e9ecef;">
                                <div>
                                    <div style="font-size:12px; font-weight:600; color:#495057;">저평점 리뷰 (1~2점)</div>
                                    <div style="font-size:19px; font-weight:800; margin:2px 0;"><%= nf.format(overview.getLowRatingSignals()) %>건</div>
                                    <div style="font-size:11px; color:#868e96;">CS 불만 사전 점검</div>
                                </div>
                                <button type="button" class="adm-btn adm-btn-sm adm-btn-outline" data-admin-action="tab" data-admin-tab="cs" data-admin-sub="cs-2">리뷰 관리</button>
                            </div>

                            <div style="display:flex; align-items:center; justify-content:space-between; padding:12px 14px; border-radius:10px; background:#f8f9fa; border:1px solid #e9ecef;">
                                <div>
                                    <div style="font-size:12px; font-weight:600; color:#495057;">환불 / 취소 주문</div>
                                    <div style="font-size:19px; font-weight:800; margin:2px 0;"><%= nf.format(overview.getRefundStateOrders()) %> / <%= nf.format(overview.getCanceledOrders()) %>건</div>
                                    <div style="font-size:11px; color:#868e96;">환불 상태 금액 <%= nf.format(overview.getRefundStateAmount()) %>원</div>
                                </div>
                            </div>
                        </div>
                    </div>
                <% } %>
			</div>
            <!-- 기간별 실적 / 키테고리별 실적 -->
            <div class="adm-sub-panel" id="sub-dash-2">
            <!-- 실적 내부 전환 버튼 (기간별 실적 / 카테고리별 실적) -->
                <div style="display:flex; gap:8px; margin-bottom:14px;">
                    <button type="button" class="adm-btn adm-btn-dark" data-perf-tab="period">📅 기간별 실적</button>
                    <button type="button" class="adm-btn adm-btn-outline" data-perf-tab="category">📂 카테고리별 실적</button>
                </div>

                <!-- [실적 1] 기간별 실적 -->
                <div id="perf-panel-period">
                <div class="adm-card">
                    <div class="adm-card-head">
                        <h3 class="adm-card-title">기간별 실적</h3>
                        <form method="get" action="Admin.wa" class="adm-period-picker" aria-label="통계 조회 기간">
                            <input type="hidden" name="tab" value="dashboard">
                            <input type="hidden" name="sub" value="dash-2">
                            <input type="hidden" name="filter" value="<%= esc(filter) %>">
                            <input type="hidden" name="analyticsKeyword" value="<%= esc(projectReport.getKeyword()) %>">
                            <input type="hidden" name="analyticsCategory" value="<%= esc(projectReport.getCategory()) %>">
                            <input type="hidden" name="analyticsSort" value="<%= projectReport.getSort().getCode() %>">
                            <% for (AdminPeriodDTO.Range option : AdminPeriodDTO.Range.values()) { %>
                                <button type="submit" name="period" value="<%= option.getCode() %>" class="adm-btn adm-btn-sm <%= periodRange == option ? "adm-btn-dark" : "adm-btn-outline" %>" aria-pressed="<%= periodRange == option %>"><%= option.getLabel() %></button>
                            <% } %>
                        </form>
                    </div>
                    <div class="adm-period-actions">
                        <button type="button" class="adm-btn adm-btn-sm adm-btn-outline" data-admin-action="sub" data-admin-tab="dashboard" data-admin-sub="dash-3">프로젝트별 성과 보기</button>
                    </div>
                    <% if (periodStats == null) { %>
                        <p role="alert" class="adm-analytics-error">기간별 통계를 조회하지 못했습니다. 실제 0건과 다릅니다. 다시 조회해 주세요.</p>
                    <% } else {
                        AdminPeriodDTO.Metrics currentMetrics = periodStats.getCurrent();
                        AdminPeriodDTO.Metrics previousMetrics = periodStats.getPrevious();
                    %>
                        <div class="adm-period-meta">
                            <div><strong>조회 기간</strong> <%= esc(periodStats.getCurrentWindow().getLabel()) %></div>
                            <div><strong>비교 기간</strong> <%= periodStats.getPreviousWindow() == null ? "없음 (전체 기간)" : esc(periodStats.getPreviousWindow().getLabel()) %></div>
                            <div><strong>마지막 집계 기준 시각</strong> <%= esc(periodStats.getAggregatedAt()) %> (KST)</div>
                        </div>
                        <div class="adm-kpi-grid adm-period-grid">
                            <div class="adm-kpi adm-period-metric adm-metric-success">
                                <div class="adm-kpi-label">유효 펀딩 신청액</div>
                                <div class="adm-kpi-val"><%= nf.format(currentMetrics.getApplicationAmount()) %>원</div>
                                <div class="adm-kpi-sub">신청 <%= nf.format(currentMetrics.getApplicationOrders()) %>건</div>
                                <div class="adm-kpi-sub"><%= esc(periodComparison(currentMetrics.getApplicationAmount(), previousMetrics == null ? null : previousMetrics.getApplicationAmount(), "원")) %></div>
                            </div>
                            <div class="adm-kpi adm-period-metric adm-metric-success">
                                <div class="adm-kpi-label">결제 성공액</div>
                                <div class="adm-kpi-val"><%= nf.format(currentMetrics.getPaymentAmount()) %>원</div>
                                <div class="adm-kpi-sub">정상 결제 <%= nf.format(currentMetrics.getPaymentOrders()) %>건</div>
                                <div class="adm-kpi-sub"><%= esc(periodComparison(currentMetrics.getPaymentAmount(), previousMetrics == null ? null : previousMetrics.getPaymentAmount(), "원")) %></div>
                            </div>
                            <div class="adm-kpi adm-period-metric">
                                <div class="adm-kpi-label">상세페이지 조회수</div>
                                <div class="adm-kpi-val"><%= nf.format(currentMetrics.getViews()) %>회</div>
                                <div class="adm-kpi-sub">조회 로그 건수</div>
                                <div class="adm-kpi-sub"><%= esc(periodComparison(currentMetrics.getViews(), previousMetrics == null ? null : previousMetrics.getViews(), "회")) %></div>
                            </div>
                            <div class="adm-kpi adm-period-metric">
                                <div class="adm-kpi-label">신규 회원 수</div>
                                <div class="adm-kpi-val"><%= nf.format(currentMetrics.getNewMembers()) %>명</div>
                                <div class="adm-kpi-sub">가입일 기준</div>
                                <div class="adm-kpi-sub"><%= esc(periodComparison(currentMetrics.getNewMembers(), previousMetrics == null ? null : previousMetrics.getNewMembers(), "명")) %></div>
                            </div>
                        </div>
                        <div class="adm-kpi-sub">오늘을 포함하며, 비교 기간도 같은 시각까지 집계합니다. 신청액과 결제액은 현재 유효·정상 상태 기준이므로 이후 취소·환불 등에 따라 과거 날짜의 값도 달라질 수 있습니다. 운영 대기 건수는 종합 현황의 현재 상태 기준입니다.</div>
                        <form method="get" action="Admin.wa" class="adm-analytics-download" aria-label="선택 기간 분석 CSV 다운로드">
                            <input type="hidden" name="mode" value="exportAnalyticsCsv">
                            <input type="hidden" name="period" value="<%= periodRange.getCode() %>">
                            <span class="adm-kpi-sub">선택 기간 분석 CSV</span>
                            <button type="submit" name="target" value="daily" class="adm-btn adm-btn-sm adm-btn-outline">일별 통계</button>
                            <button type="submit" name="target" value="categories" class="adm-btn adm-btn-sm adm-btn-outline" <%= periodStats.getCategoryPayments() == null ? "disabled" : "" %>>카테고리별 결제</button>
                            <span class="adm-kpi-sub">다운로드 시점에 재집계합니다.</span>
                        </form>
                    <% } %>
                </div>

                <!-- 펀딩 신청 · 결제 추이 그래프 (기간별 실적 전용) -->
                <article class="adm-card adm-chart-card" data-admin-chart="trend">
                    <div class="adm-card-head">
                        <h3 class="adm-card-title">📈 펀딩 신청 · 결제 추이</h3>
                        <div class="adm-chart-actions">
                            <span class="adm-pill pill-info"><%= periodRange.getLabel() %></span>
                            <button type="button" class="adm-btn adm-btn-sm adm-btn-outline" data-chart-expand="trend" disabled>
                                <i class="fa-solid fa-expand"></i> 확대
                            </button>
                        </div>
                    </div>
                    <p class="adm-chart-note">유효 신청액(신청일)과 정상 결제액(완료일, 기존 주문은 신청일 대체)을 비교합니다.</p>
                    <p class="adm-chart-message" data-chart-message role="status">차트를 불러오는 중입니다.</p>
                    <div class="adm-chart-viewport" data-chart-viewport hidden>
                        <div class="adm-chart-canvas" data-chart-canvas>
                            <canvas role="img" aria-label="날짜별 유효 펀딩 신청액과 정상 결제액"></canvas>
                        </div>
                    </div>
                </article>

                <!-- 일별 집계 데이터 (접기 제거 · 처음부터 전체 표시) -->
                <% if (periodStats != null) { %>
                <div class="adm-card">
                    <div class="adm-card-head">
                        <h3 class="adm-card-title">📅 일별 집계 데이터</h3>
                        <span class="adm-pill pill-info"><%= periodRange.getLabel() %></span>
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead>
                                <tr>
                                    <th>날짜</th>
                                    <th>신청 건수</th>
                                    <th>유효 신청액</th>
                                    <th>결제 건수</th>
                                    <th>정상 결제액</th>
                                    <th>조회수</th>
                                    <th>신규 회원</th>
                                </tr>
                            </thead>
                            <tbody>
                            <% if (periodStats.getDaily().isEmpty()) { %>
                                <tr><td colspan="7">집계된 날짜가 없습니다.</td></tr>
                            <% } else { for (AdminPeriodDTO.Daily row : periodStats.getDaily()) { %>
                                <tr>
                                    <td><%= esc(row.getDate()) %></td>
                                    <td><%= nf.format(row.getApplicationOrders()) %>건</td>
                                    <td><%= nf.format(row.getApplicationAmount()) %>원</td>
                                    <td><%= nf.format(row.getPaymentOrders()) %>건</td>
                                    <td><%= nf.format(row.getPaymentAmount()) %>원</td>
                                    <td><%= nf.format(row.getViews()) %>회</td>
                                    <td><%= nf.format(row.getNewMembers()) %>명</td>
                                </tr>
                            <% }} %>
                            </tbody>
                        </table>
                    </div>
                </div>
                <% } %>
                </div>

                <!-- [실적 2] 카테고리별 실적 -->
                <div id="perf-panel-category" style="display:none;">
                    <!-- 카테고리별 결제 성과 그래프 (상단) -->
                    <article class="adm-card adm-chart-card" data-admin-chart="categories">
                        <div class="adm-card-head">
                            <h3 class="adm-card-title">📊 카테고리별 결제 성과</h3>
                            <div class="adm-chart-actions">
                                <span class="adm-pill pill-info"><%= periodRange.getLabel() %></span>
                                <button type="button" class="adm-btn adm-btn-sm adm-btn-outline" data-chart-expand="categories" disabled>
                                    <i class="fa-solid fa-expand"></i> 확대
                                </button>
                            </div>
                        </div>
                        <p class="adm-chart-note">선택 기간의 정상 결제액 기준 내림차순 · 현재 프로젝트 카테고리로 집계합니다.</p>
                        <p class="adm-chart-message" data-chart-message role="status">차트를 불러오는 중입니다.</p>
                        <div class="adm-chart-viewport" data-chart-viewport hidden>
                            <div class="adm-chart-canvas" data-chart-canvas>
                                <canvas role="img" aria-label="카테고리별 정상 결제액"></canvas>
                            </div>
                        </div>
                    </article>

                    <!-- 카테고리별 전체 성과 요약 표 (하단) -->
                    <div class="adm-card">
                        <div class="adm-card-head">
                            <h3 class="adm-card-title">📂 카테고리별 전체 성과 요약</h3>
                            <span class="adm-pill pill-info">전체 기간 · 현재 상태</span>
                        </div>
                        <div class="adm-table-wrap">
                            <table class="adm-table">
                                <thead>
                                    <tr>
                                        <th>카테고리</th>
                                        <th>프로젝트 수</th>
                                        <th>등록 모금액</th>
                                        <th>정상 결제액</th>
                                        <th>평균 달성률</th>
                                        <th>총 서포터</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    <% if (categoryStats == null) { %>
                                        <tr><td colspan="6" class="adm-performance-empty adm-analytics-error">카테고리 요약 조회 실패</td></tr>
                                    <% } else if (categoryStats.isEmpty()) { %>
                                        <tr><td colspan="6" class="adm-performance-empty">집계할 카테고리가 없습니다.</td></tr>
                                    <% } else { for (String[] c : categoryStats) { %>
                                        <tr>
                                            <td><strong><%= esc(c[0]) %></strong></td>
                                            <td><%= c[1] %>건</td>
                                            <td class="adm-page-amount-mint"><%= nf.format(parseLongSafe(c[2])) %>원</td>
                                            <td><%= nf.format(parseLongSafe(c[5])) %>원</td>
                                            <td><%= c[3] %>%</td>
                                            <td><%= nf.format(parseIntSafe(c[4])) %>명</td>
                                        </tr>
                                    <% }} %>
                                </tbody>
                            </table>
                        </div>
                    </div>
                </div>
            </div>

            <div class="adm-sub-panel" id="sub-dash-3">
                <div class="adm-card" id="project-performance">
                    <div class="adm-card-head">
                        <h3 class="adm-card-title">프로젝트별 상세 성과</h3>
                        <% if (periodStats != null) { %>
                            <span class="adm-pill pill-info">조회 기간 <%= esc(periodStats.getCurrentWindow().getLabel()) %></span>
                        <% } %>
                    </div>
                    <form method="get" action="Admin.wa" class="adm-performance-filter">
                        <input type="hidden" name="tab" value="dashboard">
                        <input type="hidden" name="sub" value="dash-3">
                        <input type="hidden" name="filter" value="<%= esc(filter) %>">
                        <input type="hidden" name="target" value="projects">
                        <label>조회 기간<select name="period" class="adm-select">
                            <% for (AdminPeriodDTO.Range option : AdminPeriodDTO.Range.values()) { %>
                                <option value="<%= option.getCode() %>" <%= periodRange == option ? "selected" : "" %>><%= option.getLabel() %></option>
                            <% } %>
                        </select></label>
                        <label>프로젝트 검색<input type="search" name="analyticsKeyword" value="<%= esc(projectReport.getKeyword()) %>" class="adm-input" placeholder="프로젝트명 또는 ID" maxlength="100"></label>
                        <label>카테고리<select name="analyticsCategory" class="adm-select">
                            <option value="">전체 카테고리</option>
                            <% if (!projectReport.getCategory().isEmpty() && !projectReport.getCategories().contains(projectReport.getCategory())) { %>
                                <option value="<%= esc(projectReport.getCategory()) %>" selected><%= esc(projectReport.getCategory()) %> (현재 목록에 없음)</option>
                            <% } %>
                            <% for (String category : projectReport.getCategories()) { %>
                                <option value="<%= esc(category) %>" <%= category.equals(projectReport.getCategory()) ? "selected" : "" %>><%= esc(category) %></option>
                            <% } %>
                        </select></label>
                        <label>정렬<select name="analyticsSort" class="adm-select">
                            <% for (AdminProjectPerformanceDTO.Sort sort : AdminProjectPerformanceDTO.Sort.values()) { %>
                                <option value="<%= sort.getCode() %>" <%= sort == projectReport.getSort() ? "selected" : "" %>><%= sort.getLabel() %></option>
                            <% } %>
                        </select></label>
                        <button type="submit" class="adm-btn adm-btn-dark">조회</button>
                        <button type="submit" name="mode" value="exportAnalyticsCsv" class="adm-btn adm-btn-outline" <%= projectReport.isAvailable() ? "" : "disabled" %>>검색 조건 CSV</button>
                    </form>
                    <details class="adm-performance-guide">
                        <summary>지표 및 CSV 집계 기준</summary>
                        <p class="adm-chart-note">조회·신청은 조회일·신청일, 결제는 완료일(미기록 시 신청일) 기준입니다. 신청 비율은 유효 신청건수 / 상세페이지 조회 로그 수이며, 100%를 넘을 수 있습니다. 조회수가 0이면 비율을 표시하지 않습니다. 달성률은 현재 프로젝트에 저장된 수치입니다. 활동이 없는 프로젝트도 표시하며, 삭제된 프로젝트의 기록은 목록에서 제외합니다. CSV는 입력한 조건의 전체 결과를 다운로드 시점에 집계합니다.</p>
                    </details>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead><tr><th>ID</th><th>프로젝트명</th><th>카테고리</th><th>조회수</th><th>유효 신청건수</th><th>신청 비율</th><th>결제건수</th><th>정상 결제액</th><th>현재 달성률</th></tr></thead>
                            <tbody>
                                <% if (!projectReport.isAvailable()) { %>
                                    <tr><td colspan="9" class="adm-performance-empty adm-analytics-error">프로젝트 성과 조회 실패. 실제 0건과 다릅니다.</td></tr>
                                <% } else if (projectReport.getRows().isEmpty()) { %>
                                    <tr><td colspan="9" class="adm-performance-empty">검색 조건에 맞는 프로젝트가 없습니다.</td></tr>
                                <% } else { for (AdminProjectPerformanceDTO row : projectReport.getRows()) { %>
                                    <tr>
                                        <td>#<%= row.getId() %></td>
                                        <td><a href="Detail.wa?id=<%= row.getId() %>" class="adm-page-performance-link"><%= esc(row.getTitle().isEmpty() ? "제목 없음" : row.getTitle()) %></a></td>
                                        <td><%= esc(row.getCategory()) %></td>
                                        <td><%= nf.format(row.getViews()) %>회</td>
                                        <td><%= nf.format(row.getApplications()) %>건</td>
                                        <td><span class="adm-pill pill-info"><%= row.getApplicationRate() == null ? "—" : String.format(Locale.KOREA, "%.1f%%", row.getApplicationRate()) %></span></td>
                                        <td><%= nf.format(row.getPaymentOrders()) %>건</td>
                                        <td class="adm-page-bold-cell"><%= nf.format(row.getPaymentAmount()) %>원</td>
                                        <td><%= row.getAchievementRate() == null ? "—" : nf.format(row.getAchievementRate()) + "%" %></td>
                                    </tr>
                                <% }} %>
                            </tbody>
                        </table>
                    </div>
                    <% if (projectReport.isAvailable()) { %>
                        <form method="get" action="Admin.wa" class="adm-performance-pages">
                            <input type="hidden" name="tab" value="dashboard">
                            <input type="hidden" name="sub" value="dash-3">
                            <input type="hidden" name="period" value="<%= periodRange.getCode() %>">
                            <input type="hidden" name="filter" value="<%= esc(filter) %>">
                            <input type="hidden" name="analyticsKeyword" value="<%= esc(projectReport.getKeyword()) %>">
                            <input type="hidden" name="analyticsCategory" value="<%= esc(projectReport.getCategory()) %>">
                            <input type="hidden" name="analyticsSort" value="<%= projectReport.getSort().getCode() %>">
                            <span>검색 결과 <%= nf.format(projectReport.getTotalCount()) %>건 · <%= projectReport.getPage() %> / <%= projectReport.getPageCount() %> 페이지</span>
                            <div>
                                <button type="submit" name="analyticsPage" value="<%= projectReport.getPage() - 1 %>" class="adm-btn adm-btn-sm adm-btn-outline" <%= projectReport.getPage() <= 1 ? "disabled" : "" %>>이전</button>
                                <button type="submit" name="analyticsPage" value="<%= projectReport.getPage() + 1 %>" class="adm-btn adm-btn-sm adm-btn-outline" <%= projectReport.getPage() >= projectReport.getPageCount() ? "disabled" : "" %>>다음</button>
                            </div>
                        </form>
                    <% } %>
                </div>
            </div>
        </section>


        <!-- =================================================================
             [3. 분석 > 시스템 로그 · 백업]
             ================================================================= -->
        <section class="adm-section" id="sec-system">
            <div class="adm-sec-header"><h2>⚙️ 시스템 로그 · 데이터 백업</h2></div>
            <div class="adm-sub-tabs">
                <button type="button" class="adm-sub-btn" id="subbtn-sys-1" data-admin-action="sub" data-admin-tab="system" data-admin-sub="sys-1">상품 조회 로그</button>
                <button type="button" class="adm-sub-btn" id="subbtn-sys-2" data-admin-action="sub" data-admin-tab="system" data-admin-sub="sys-2">데이터 백업 (CSV)</button>
                <button type="button" class="adm-sub-btn" id="subbtn-sys-3" data-admin-action="sub" data-admin-tab="system" data-admin-sub="sys-3">작업 감사 로그 (원복)</button>
                <button type="button" class="adm-sub-btn" id="subbtn-sys-4" data-admin-action="sub" data-admin-tab="system" data-admin-sub="sys-4">서버 진단 · AI 상태</button>
            </div>

            <!-- 상품 조회 로그 -->
            <div class="adm-sub-panel" id="sub-sys-1">
                <div class="adm-card">
                    <div class="adm-toolbar">
                        <h3 class="adm-card-title">실시간 상세페이지 조회 로그 (<%= viewLogs.size() %>건)</h3>
                        <input type="text" class="adm-search" placeholder="🔍 사용자, 프로젝트 검색..." data-admin-table="tbl-sys-1">
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table" id="tbl-sys-1">
                            <thead><tr><th>로그ID</th><th>조회시각</th><th>방문자</th><th>카테고리</th><th>조회한 프로젝트</th><th>메이커</th></tr></thead>
                            <tbody>
                                <% for (String[] v : viewLogs) { %>
                                    <tr>
                                        <td>#<%= v[0] %></td>
                                        <td class="adm-page-muted-cell"><%= esc(v[7]) %></td>
                                        <td><strong><%= esc(v[2]) %></strong> (<%= esc(v[1]) %>)</td>
                                        <td><%= esc(v[5]) %></td>
                                        <td><a href="Detail.wa?id=<%= v[3] %>" class="adm-page-performance-link"><%= esc(v[4]) %></a></td>
                                        <td><%= esc(v[6]) %></td>
                                    </tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <!-- 데이터 백업 -->
            <div class="adm-sub-panel" id="sub-sys-2">
                <div class="adm-card">
                    <div class="adm-card-head"><h3 class="adm-card-title">📦 원클릭 엑셀(CSV) 데이터 백업</h3></div>
                    <div class="adm-page-campaign-actions">
                        <a href="Admin.wa?mode=exportCsv&target=orders" class="adm-btn adm-btn-green"><i class="fa-solid fa-download"></i> 결제/주문 전체 백업</a>
                        <a href="Admin.wa?mode=exportCsv&target=settlement" class="adm-btn adm-btn-blue"><i class="fa-solid fa-download"></i> 정산 원장 전체 백업</a>
                        <% if (canViewWithdrawn) { %>
                            <a href="Admin.wa?mode=exportCsv&target=members" class="adm-btn adm-btn-purple"><i class="fa-solid fa-download"></i> 회원 전체 백업</a>
                        <% } %>
                        <a href="Admin.wa?mode=exportCsv&target=audit" class="adm-btn adm-btn-dark"><i class="fa-solid fa-download"></i> 작업 감사 로그 백업</a>
                    </div>
                </div>
                <div class="adm-card">
                    <div class="adm-card-head"><h3 class="adm-card-title">DB 테이블별 실시간 적재 건수</h3></div>
                    <div class="adm-kpi-grid">
                        <% for (Map.Entry<String, Integer> t : tableRowCounts.entrySet()) { %>
                            <div class="adm-kpi">
                                <div class="adm-kpi-label"><%= esc(t.getKey()) %></div>
                                <div class="adm-kpi-val"><%= nf.format(t.getValue()) %>건</div>
                            </div>
                        <% } %>
                    </div>
                </div>
            </div>

            <!-- 작업 감사 로그 + 1클릭 원복 -->
            <div class="adm-sub-panel" id="sub-sys-3">
                <div class="adm-card">
                    <div class="adm-toolbar">
                        <h3 class="adm-card-title">🔒 관리자 · AI 오토파일럿 작업 감사 기록</h3>
                        <a href="Admin.wa?mode=exportCsv&target=audit" class="adm-btn adm-btn-sm adm-btn-outline">감사 로그 CSV</a>
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead>
                                <tr><th>ID</th><th>실행자</th><th>작업유형</th><th>대상</th><th>상세 내용</th><th>일시</th><th>되돌리기</th></tr>
                            </thead>
                            <tbody>
                                <% if (auditLogs.isEmpty()) { %>
                                    <tr><td colspan="7" class="adm-page-campaign-empty">기록된 감사 로그가 없습니다.</td></tr>
                                <% } else { for (String[] lg : auditLogs) {
                                    boolean canUndo = "PROJECT".equals(lg[3])
                                        && lg[4] != null && lg[4].matches("\\d+")
                                        && ("PROJECT_APPROVED".equals(lg[2]) || "PROJECT_REJECTED".equals(lg[2]) || "EDIT_ALLOWED".equals(lg[2]));
                                    String undoTargetStatus = "EDIT_ALLOWED".equals(lg[2]) ? "EDIT_REQ" : "PENDING";
                                %>
                                    <tr>
                                        <td>#<%= lg[0] %></td>
                                        <td><strong><%= esc(lg[1]) %></strong></td>
                                        <td><span class="adm-pill pill-info"><%= esc(lg[2]) %></span></td>
                                        <td><%= esc(lg[3]) %> (#<%= esc(lg[4]) %>)</td>
                                        <td><%= esc(lg[5]) %></td>
                                        <td class="adm-page-muted-nowrap"><%= esc(lg[6]) %></td>
                                        <td class="adm-page-nowrap">
                                            <% if (canUndo) { %>
                                                <form action="AdminStatusAction.wa" method="post" class="adm-page-inline-form" data-admin-confirm="프로젝트 #<%= esc(lg[4]) %>의 처리를 취소하고 [<%= esc(undoTargetStatus) %>] 상태로 되돌릴까요?">
                                                    <input type="hidden" name="cmd" value="UNDO_AI_PROJECT">
                                                    <input type="hidden" name="tab" value="system">
                                                    <input type="hidden" name="sub" value="sys-3">
                                                    <input type="hidden" name="productId" value="<%= esc(lg[4]) %>">
                                                    <input type="hidden" name="undoStatus" value="<%= undoTargetStatus %>">
                                                    <button type="submit" class="adm-btn adm-btn-sm adm-btn-outline">↩ 원복</button>
                                                </form>
                                            <% } else { %>
                                                <span class="adm-page-small-muted">-</span>
                                            <% } %>
                                        </td>
                                    </tr>
                                <% }} %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <!-- 서버 진단 · AI 상태 -->
            <div class="adm-sub-panel" id="sub-sys-4">
                <div class="adm-traffic-box <%= isDbHealthy ? "green" : "red" %>">
                    <div class="adm-traffic-dot"></div>
                    <div>
                        <div class="adm-page-system-value">
                            <%= isDbHealthy ? "초록불 (정상): 서버와 데이터베이스가 쾌적하게 작동 중입니다." : "빨간불 (점검 필요): 데이터베이스 연결 상태를 확인해 주세요." %>
                        </div>
                        <div class="adm-page-system-note">DB 응답 상태: <%= esc(serverDiag.get("dbStatus")) %> · 메모리: <%= esc(serverDiag.get("memoryUsed")) %></div>
                    </div>
                </div>

                <div class="adm-grid-2">
                    <div class="adm-card">
                        <div class="adm-card-head"><h3 class="adm-card-title">서버 환경 상세 진단</h3></div>
                        <table class="adm-table">
                            <tbody>
                                <% for (Map.Entry<String, String> d : serverDiag.entrySet()) { %>
                                    <tr><th class="adm-page-setting-heading-width"><%= esc(d.getKey()) %></th><td><%= esc(d.getValue()) %></td></tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>

                    <div class="adm-card">
                        <div class="adm-card-head"><h3 class="adm-card-title">🤖 로컬 LLM (Ollama EXAONE 3.5) 가동 상태</h3></div>
                        <p class="adm-page-settings-description">
                            외부 유료 API 키 없이 <strong>로컬 Ollama 서버(exaone3.5:2.4b)</strong>와 <strong>1시간 주기 무인 스케줄러</strong>가 자동 연동되어 무료로 작동 중입니다.<br>
                            Ollama가 일시 중지되더라도 기본 규칙 엔진으로 자동 전환되어 무중단 운영됩니다.
                        </p>
                        <form action="AdminStatusAction.wa" method="post" class="adm-page-setting-actions">
                            <input type="hidden" name="cmd" value="SAVE_API_KEY">
                            <input type="hidden" name="tab" value="system">
                            <input type="hidden" name="sub" value="sys-4">
                            <input type="password" name="apiKey" class="adm-input" value="<%= esc(savedApiKey) %>" placeholder="예비 API Key (미입력 시 로컬 LLM 전용)">
                            <button type="submit" class="adm-btn adm-btn-blue">저장</button>
                        </form>
                    </div>
                </div>
                <% String savedAlertEmail = autoConfigs.containsKey("ALERT_EMAIL") ? autoConfigs.get("ALERT_EMAIL")[0] : ""; %>
                <div class="adm-card adm-page-setting-card">
                    <div class="adm-card-head">
                        <h3 class="adm-card-title">📧 관리자 이메일 자동 알림 (예외 건 발생 시 즉시 보고)</h3>
                        <span class="adm-pill <%= !savedAlertEmail.isEmpty() ? "pill-ok" : "pill-gray" %>">
                            <%= !savedAlertEmail.isEmpty() ? "연동됨" : "미설정" %>
                        </span>
                    </div>
                    <p class="adm-page-settings-description">
                        알림을 받을 이메일 주소를 등록해 두면, <strong>환불 동반 취소 · 이상 거래(FDS) · 저평점 리뷰</strong>가 발생할 때만 자동으로 메일을 보냅니다.
                    </p>
                    <div class="adm-page-settings-actions">
                        <form action="AdminStatusAction.wa" method="post" class="adm-page-email-form">
                            <input type="hidden" name="cmd" value="SAVE_ALERT_EMAIL">
                            <input type="hidden" name="tab" value="system">
                            <input type="hidden" name="sub" value="sys-4">
                            <input type="email" name="alertEmail" class="adm-input adm-page-email-input" value="<%= esc(savedAlertEmail) %>" placeholder="admin@example.com" required>
                            <button type="submit" class="adm-btn adm-btn-blue">저장</button>
                        </form>
                        <form action="AdminStatusAction.wa" method="post">
                            <input type="hidden" name="cmd" value="TEST_ALERT_EMAIL">
                            <input type="hidden" name="tab" value="system">
                            <input type="hidden" name="sub" value="sys-4">
                            <button type="submit" class="adm-btn adm-btn-mint">🔔 테스트 메일 보내기</button>
                        </form>
                    </div>
                </div>
            </div>
        </section>

    </main>
</div>

<!-- 반려 사유 입력 모달 -->
<div class="adm-modal-backdrop" id="rejectModal">
    <div class="adm-modal">
        <h3 class="adm-page-reject-heading">프로젝트 반려 및 보완 사유 작성</h3>
        <p id="rejectModalTitle" class="adm-page-reject-title"></p>
        <form action="AdminStatusAction.wa" method="post">
            <input type="hidden" name="cmd" id="rejectCmd" value="PROJECT_STATUS">
            <input type="hidden" name="action" value="REJECTED">
            <input type="hidden" name="tab" value="projects">
            <input type="hidden" name="sub" id="rejectModalSub" value="proj-1">
            <input type="hidden" name="filter" value="<%= esc(filter) %>">
            <input type="hidden" name="productId" id="rejectProductId">
            <textarea name="rejectReason" id="rejectReasonInput" class="adm-textarea" placeholder="메이커에게 전달할 보완·반려 사유를 입력하세요." required></textarea>
            <div class="adm-page-reject-actions">
                <button type="button" class="adm-btn adm-btn-outline" data-admin-action="modal-close" data-admin-modal="rejectModal">취소</button>
                <button type="submit" class="adm-btn adm-btn-amber">반려 확정</button>
            </div>
        </form>
    </div>
</div>

<!-- 요청사항 상세 폼 확인 및 승인/반려 모달 -->
<div class="adm-modal-backdrop" id="reviewFormModal">
    <div class="adm-modal adm-page-review-modal">
        <div class="adm-page-review-heading">
            <div class="adm-page-review-heading-info">
                <span id="rfReqBadge" class="adm-pill pill-info">등록요청</span>
                <span id="rfStateBadge" class="adm-pill pill-warn">승인 대기</span>
                <strong id="rfPidText" class="adm-page-review-project-id"></strong>
            </div>
            <button type="button" data-admin-action="modal-close" data-admin-modal="reviewFormModal" class="adm-page-review-close">✕</button>
        </div>

        <table class="adm-table adm-page-review-table">
            <tbody>
                <tr><th class="adm-page-review-label-width">프로젝트명</th><td id="rfTitle" class="adm-page-bold-cell"></td></tr>
                <tr><th>메이커 / 분류</th><td id="rfMakerCat"></td></tr>
                <tr><th>목표 / 모금액</th><td id="rfMoney"></td></tr>
                <tr><th>등록 스토리</th><td id="rfCore" class="adm-page-review-core"></td></tr>
                <tr><th id="rfReasonLabel">요청 사유</th><td id="rfReason" class="adm-page-review-reason"></td></tr>
            </tbody>
        </table>

        <form id="reviewDecisionForm" action="AdminStatusAction.wa" method="post">
            <input type="hidden" name="cmd" id="rfCmd" value="">
            <input type="hidden" name="action" id="rfAction" value="">
            <input type="hidden" name="tab" value="projects">
            <input type="hidden" name="sub" value="proj-1">
            <input type="hidden" name="filter" value="<%= esc(filter) %>">
            <input type="hidden" name="productId" id="rfProductId" value="">

            <div class="adm-page-review-reject">
                <label class="adm-page-review-reject-label">
                    반려 시 전달할 사유 (반려 버튼 클릭 시 전송)
                </label>
                <textarea name="rejectReason" id="rfRejectReason" class="adm-textarea adm-page-review-reject-input"
                          placeholder="반려 사유를 입력하세요."></textarea>
            </div>

            <div class="adm-page-review-footer">
                <button type="button" class="adm-btn adm-btn-outline" data-admin-action="modal-close" data-admin-modal="reviewFormModal">닫기</button>
                <div class="adm-page-review-buttons">
                    <button type="button" id="rfApproveBtn" class="adm-btn adm-btn-green" data-admin-action="review-decision" data-admin-decision="APPROVE">등록승인</button>
                    <button type="button" id="rfRejectBtn" class="adm-btn adm-btn-amber" data-admin-action="review-decision" data-admin-decision="REJECT">등록반려</button>
                </div>
            </div>
        </form>
    </div>
</div>
<!-- 이상 거래(FDS) 결제 예약 취소/승인 사유 입력 모달 -->
<div class="adm-modal-backdrop" id="fdsActionModal">
    <div class="adm-modal adm-page-review-modal">
        <div class="adm-page-review-heading">
            <div class="adm-page-review-heading-info">
                <span id="fdsActionBadge" class="adm-pill pill-bad">결제 예약 취소</span>
                <span id="fdsStateBadge" class="adm-pill pill-ok">예약 승인됨</span>
                <strong id="fdsOrderIdText" class="adm-page-review-project-id"></strong>
            </div>
            <button type="button" data-fds-modal-close class="adm-page-review-close">✕</button>
        </div>

        <table class="adm-table adm-page-review-table">
            <tbody>
                <tr><th class="adm-page-review-label-width">프로젝트명</th><td id="fdsModalProject" class="adm-page-bold-cell"></td></tr>
                <tr><th>서포터</th><td id="fdsModalSupporter"></td></tr>
                <tr><th>결제금액</th><td id="fdsModalAmount" class="adm-page-penalty-value"></td></tr>
                <tr><th>주문일시</th><td id="fdsModalDate"></td></tr>
            </tbody>
        </table>

        <form id="fdsActionForm" action="AdminStatusAction.wa" method="post">
            <input type="hidden" name="cmd" value="ORDER_STATUS">
            <input type="hidden" name="tab" value="finance">
            <input type="hidden" name="sub" value="fin-4">
            <input type="hidden" name="orderId" id="fdsFormOrderId" value="">
            <input type="hidden" name="payStatus" id="fdsFormPayStatus" value="">

            <div class="adm-page-review-reject">
                <label class="adm-page-review-reject-label" for="fdsReasonCategory">
                    이상 거래 조치 유형 (필수)
                </label>
                <select name="reasonCategory" id="fdsReasonCategory" class="adm-select" style="margin-bottom:8px;" required>
                    <option value="">조치 유형을 선택해 주세요</option>
                    <option value="비정상 고액·다량 주문 감지">비정상 고액·다량 주문 감지</option>
                    <option value="단시간 반복 결제 / 어뷰징 의심">단시간 반복 결제 / 어뷰징 의심</option>
                    <option value="허위·사기 프로젝트 직권 보호 조치">허위·사기 프로젝트 직권 보호 조치</option>
                    <option value="결제 오류 / 중복 승인 보정">결제 오류 / 중복 승인 보정</option>
                    <option value="정상 거래 확인">정상 거래 확인 (예약 승인 시)</option>
                    <option value="기타 관리자 직권 조치">기타 관리자 직권 조치</option>
                </select>
                <label class="adm-page-review-reject-label" for="fdsReasonInput">
                    상세 처리 사유 입력 (환불 전표 및 감사 로그 기록 · 필수)
                </label>
                <textarea name="reason" id="fdsReasonInput" class="adm-textarea adm-page-review-reject-input"
                          placeholder="이상 거래 판단 근거 또는 승인 사유를 구체적으로 입력하세요." required></textarea>
            </div>

            <div class="adm-page-review-footer">
                <button type="button" class="adm-btn adm-btn-outline" data-fds-modal-close>닫기</button>
                <div class="adm-page-review-buttons">
                    <button type="submit" id="fdsSubmitBtn" class="adm-btn adm-btn-red">결제 예약 취소 확정</button>
                </div>
            </div>
        </form>
    </div>
</div>
<!-- 1:1 문의 / 신고 상세 및 답변 모달 -->
<div class="adm-modal-backdrop" id="csAnswerModal">
    <div class="adm-modal adm-page-review-modal">
        <div class="adm-page-review-heading">
            <div class="adm-page-review-heading-info">
                <span id="csModalCatBadge" class="adm-pill pill-gray">분류</span>
                <span id="csModalStateBadge" class="adm-pill pill-warn">답변 대기</span>
                <strong id="csModalTypeTitle" class="adm-page-review-project-id">1:1 문의 상세</strong>
            </div>
            <button type="button" data-cs-modal-close class="adm-page-review-close">✕</button>
        </div>

        <table class="adm-table adm-page-review-table">
            <tbody>
                <tr><th class="adm-page-review-label-width">제목</th><td id="csModalTitle" class="adm-page-bold-cell"></td></tr>
                <tr><th>작성자 / 일시</th><td id="csModalMeta"></td></tr>
                <tr><th>내용</th><td id="csModalContent" style="white-space:pre-wrap; line-height:1.5;"></td></tr>
            </tbody>
        </table>

        <form id="csAnswerForm" action="AdminStatusAction.wa" method="post">
            <input type="hidden" name="cmd" id="csFormCmd" value="QNA_ANSWER">
            <input type="hidden" name="tab" value="cs">
            <input type="hidden" name="sub" id="csFormSub" value="cs-1">
            <input type="hidden" name="qnaId" id="csFormTargetId" value="">

            <div class="adm-page-review-reject">
                <label class="adm-page-review-reject-label">관리자 답변</label>
                <textarea name="answer" id="qna-ans-modal" class="adm-textarea adm-page-review-reject-input"
                          placeholder="답변을 입력하거나 아래 [AI 답변 자동 작성] 버튼을 누르세요." required></textarea>
            </div>

            <div class="adm-page-review-footer">
                <button type="button" class="adm-btn adm-btn-outline" data-cs-modal-close>닫기</button>
                <div class="adm-page-review-buttons">
                    <button type="button" id="csModalAiBtn" class="adm-btn adm-btn-purple" data-admin-action="cs-draft">
                        <i class="fa-solid fa-wand-magic-sparkles"></i> AI 답변 자동 작성
                    </button>
                    <button type="submit" class="adm-btn adm-btn-blue">답변 등록</button>
                </div>
            </div>
        </form>
    </div>
</div>

<!-- 리뷰 상세 확인 및 삭제 모달 -->
<div class="adm-modal-backdrop" id="csReviewModal">
    <div class="adm-modal adm-page-review-modal">
        <div class="adm-page-review-heading">
            <div class="adm-page-review-heading-info">
                <span id="rvModalStarBadge" class="adm-pill pill-ok">★ 5점</span>
                <strong class="adm-page-review-project-id">리뷰 상세 확인</strong>
            </div>
            <button type="button" data-review-modal-close class="adm-page-review-close">✕</button>
        </div>

        <table class="adm-table adm-page-review-table">
            <tbody>
                <tr><th class="adm-page-review-label-width">대상 프로젝트</th><td id="rvModalProject" class="adm-page-bold-cell"></td></tr>
                <tr><th>작성자 / 일시</th><td id="rvModalMeta"></td></tr>
                <tr><th>리뷰 내용</th><td id="rvModalContent" style="white-space:pre-wrap; line-height:1.5;"></td></tr>
            </tbody>
        </table>

        <form id="csReviewDeleteForm" action="AdminStatusAction.wa" method="post">
            <input type="hidden" name="cmd" value="COMMENT_DELETE">
            <input type="hidden" name="tab" value="cs">
            <input type="hidden" name="sub" value="cs-2">
            <input type="hidden" name="commentId" id="rvFormCommentId" value="">

            <div class="adm-page-review-footer">
                <button type="button" class="adm-btn adm-btn-outline" data-review-modal-close>닫기</button>
                <div class="adm-page-review-buttons">
                    <button type="submit" class="adm-btn adm-btn-red">이 리뷰 삭제</button>
                </div>
            </div>
        </form>
    </div>
</div>
<!-- 메이커 정산 명세서 모달 -->
<div class="adm-modal-backdrop" id="statementModal">
    <div class="adm-modal">
        <h3 class="adm-page-settlement-heading">📄 S-M-L 메이커 정산 명세서</h3>
        <table class="adm-table adm-page-settlement-table">
            <tbody>
                <tr><th>프로젝트</th><td id="stTitle"></td></tr>
                <tr><th>메이커</th><td id="stMaker"></td></tr>
                <tr><th id="stTotalLabel">결제 완료 금액</th><td id="stTotal"></td></tr>
                <tr><th>플랫폼 수수료 (20%)</th><td id="stFee" class="adm-page-settlement-fee"></td></tr>
                <tr><th>메이커 정산액 (80%)</th><td id="stPayout" class="adm-page-settlement-payout"></td></tr>
                <tr><th>정산 상태 / 일시</th><td id="stMeta"></td></tr>
            </tbody>
        </table>
        <div class="adm-page-settlement-actions">
            <button type="button" class="adm-btn adm-btn-blue" data-admin-action="print"><i class="fa-solid fa-print"></i> 인쇄 / PDF</button>
            <button type="button" class="adm-btn adm-btn-outline" data-admin-action="modal-close" data-admin-modal="statementModal">닫기</button>
        </div>
    </div>
</div>

<!-- 분석 차트 확대: 원본 차트 데이터를 별도 캔버스에 다시 렌더링한다. -->
<dialog id="adminChartDialog" class="adm-chart-dialog" aria-labelledby="adminChartDialogTitle">
    <div class="adm-card-head">
        <h3 id="adminChartDialogTitle" class="adm-card-title"></h3>
        <button type="button" class="adm-btn adm-btn-outline" id="adminChartClose" autofocus>닫기</button>
    </div>
    <p class="adm-chart-note" id="adminChartDialogNote"></p>
    <div class="adm-chart-dialog-viewport"><div class="adm-chart-canvas" id="adminChartDialogContainer"><canvas id="adminChartDialogCanvas" role="img"></canvas></div></div>
</dialog>

<script type="application/json" id="adminChartData"><%= adminChartDataJson %></script>
<script src="<%= request.getContextPath() %>/js/wadiz_admin_charts.js?v=8"></script>
<script src="<%= request.getContextPath() %>/js/wadiz_admin_purchase.js?v=2"></script>
<script src="<%= request.getContextPath() %>/js/wadiz_admin_settlement.js?v=2"></script>
<script src="<%= request.getContextPath() %>/js/wadiz_admin.js?v=13"></script>
</body>
</html>