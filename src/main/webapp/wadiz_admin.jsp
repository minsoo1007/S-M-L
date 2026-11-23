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
    <link rel="stylesheet" href="wadiz_style.css?v=12">
    <link rel="stylesheet" href="css/admin_autopilot.css?v=7">
    <link rel="stylesheet" href="css/admin_purchase_history.css?v=4">
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
</head>
<body class="adm-body">

<!-- 상단 통합 네비게이션 -->
<header class="adm-topbar">
    <div class="adm-brand">
        <i class="fa-solid fa-robot" style="color:#00c4c4;"></i>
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
        <button type="button" class="adm-nav-btn" id="nav-projects" onclick="switchTab('projects', 'proj-1')">
            <span class="adm-nav-left"><i class="fa-solid fa-clipboard-check"></i>프로젝트 심사</span>
            <span class="adm-nav-badge <%= totalReviewTodo > 0 ? "warn" : "" %>"><%= totalReviewTodo %></span>
        </button>
        <button type="button" class="adm-nav-btn" id="nav-finance" onclick="switchTab('finance', 'fin-1')">
            <span class="adm-nav-left"><i class="fa-solid fa-won-sign"></i>재무 · 결제</span>
            <span class="adm-nav-badge <%= !anomalyOrders.isEmpty() ? "danger" : "" %>"><%= !anomalyOrders.isEmpty() ? ("주의 " + anomalyOrders.size()) : "20/80" %></span>
        </button>

        <div class="adm-side-caption" style="margin-top:16px;">2. 관리</div>
        <button type="button" class="adm-nav-btn" id="nav-crm" onclick="switchTab('crm', 'crm-1')">
            <span class="adm-nav-left"><i class="fa-solid fa-users"></i>회원 관리</span>
            <span class="adm-nav-badge"><%= stat.getTotalMembers() %></span>
        </button>
        <button type="button" class="adm-nav-btn" id="nav-cs" onclick="switchTab('cs', 'cs-1')">
            <span class="adm-nav-left"><i class="fa-solid fa-headset"></i>게시판 관리</span>
            <span class="adm-nav-badge <%= stat.getWaitingQnaCount() > 0 ? "warn" : "" %>"><%= stat.getWaitingQnaCount() %></span>
        </button>

        <div class="adm-side-caption" style="margin-top:16px;">3. 분석</div>
        <button type="button" class="adm-nav-btn" id="nav-dashboard" onclick="switchTab('dashboard', 'dash-1')">
            <span class="adm-nav-left"><i class="fa-solid fa-gauge-high"></i>종합 브리핑 · 통계</span>
            <span class="adm-nav-badge">요약</span>
        </button>
        <button type="button" class="adm-nav-btn" id="nav-system" onclick="switchTab('system', 'sys-1')">
            <span class="adm-nav-left"><i class="fa-solid fa-server"></i>시스템 로그 · 백업</span>
            <span class="adm-nav-badge"><%= isDbHealthy ? "정상" : "점검" %></span>
        </button>

        <!-- 사이드바 하단: 전역 AI 오토파일럿 관제 박스 -->
        <div class="adm-side-autopilot">
            <h4 style="margin-bottom:6px;"><i class="fa-solid fa-robot" style="color:#00c4c4;"></i> AI 무인 오토파일럿</h4>
            <div style="font-size:11px; color:#00e5e5; font-weight:700; margin-bottom:10px;">
                ● 1시간 주기 백그라운드 자동 운영 중
            </div>

            <label style="display:flex; align-items:center; gap:6px; font-size:12px; color:#cbd5e1; margin-bottom:10px; cursor:pointer;">
                <input type="checkbox" id="ttsEnabledChk" style="accent-color:#00c4c4;">
                <span>🔊 완료 알림 음성 듣기</span>
            </label>

            <div style="display:flex; flex-direction:column; gap:7px;">
                <button type="button" class="adm-btn adm-btn-purple" style="width:100%; justify-content:center; padding:9px 10px; font-size:12.5px;" onclick="readDailyBriefing()">
                    <i class="fa-solid fa-volume-high"></i> 오늘 브리핑 듣기
                </button>
                <button type="button" class="adm-btn adm-btn-mint" style="width:100%; justify-content:center; padding:9px 10px; font-size:12.5px;" onclick="executeAiCommand('RUN_AUTOPILOT_ALL', false, this)">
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
                <button type="button" onclick="this.parentElement.style.display='none'" style="background:none; border:none; cursor:pointer; font-weight:900; color:#087f5b;">✕</button>
            </div>
        <% } %>

        <!-- 현재 탭에 맞는 AI 퀵 액션 바 (불필요한 탭에서는 자동 숨김) -->
        <div id="admContextAiBar" style="display:none; background:#141923; color:#fff; border-radius:12px; padding:10px 16px; margin-bottom:14px; align-items:center; justify-content:space-between; flex-wrap:wrap; gap:10px;">
            <div style="display:flex; align-items:center; gap:8px; font-size:13px; font-weight:800;">
                <i class="fa-solid fa-wand-magic-sparkles" style="color:#00c4c4;"></i>
                <span id="admContextAiLabel">AI 퀵 액션</span>
            </div>
            <div style="display:flex; gap:8px; flex-wrap:wrap;">
                <button type="button" class="adm-btn adm-btn-sm adm-btn-green adm-ctx-btn" data-tabs="projects" onclick="executeAiCommand('SMART_BATCH_REVIEW', false, this)">
                    <i class="fa-solid fa-check-double"></i> AI 일괄 심사 (승인·반려·수정·무결제취소)
                </button>
                <button type="button" class="adm-btn adm-btn-sm adm-btn-blue adm-ctx-btn" data-tabs="cs" onclick="executeAiCommand('AUTO_CS_ANSWER_ALL', false, this)">
                    <i class="fa-solid fa-comments"></i> 미답변 문의 AI 일괄 답변 (<%= stat.getWaitingQnaCount() %>건)
                </button>
                <button type="button" class="adm-btn adm-btn-sm adm-btn-dark adm-ctx-btn" data-tabs="finance" onclick="executeAiCommand('AUTO_SETTLE_ALL', false, this)">
                    <i class="fa-solid fa-won-sign"></i> 마감 프로젝트 일괄 정산 (80%)
                </button>
                <button type="button" class="adm-btn adm-btn-sm adm-btn-red adm-ctx-btn" data-tabs="finance" onclick="executeAiCommand('AUTO_REFUND_ALL', true, this)">
                    <i class="fa-solid fa-rotate-left"></i> 미달성 마감 일괄 환불
                </button>
                <button type="button" class="adm-btn adm-btn-sm adm-btn-outline adm-ctx-btn" data-tabs="finance,dashboard" style="background:#fff;" onclick="executeAiCommand('EXPORT_CSV:orders', false, this)">
                    <i class="fa-solid fa-file-excel"></i> 매출 엑셀 다운로드
                </button>
            </div>
        </div>

        <!-- AI 실행 결과 및 음성 브리핑 출력 박스 -->
        <div id="aiReplyBox" class="adm-ai-reply" style="margin-bottom:14px;"></div>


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
                
                <div class="adm-card" style="border: 1.5px solid #00c4c4; background: #f3fdfc; margin-bottom: 14px;">
                    <div style="display:flex; justify-content:space-between; align-items:center; flex-wrap:wrap; gap:10px;">
                        <div>
                            <div style="font-size:14.5px; font-weight:900; color:#087f5b;">
                                <i class="fa-solid fa-robot"></i> AI 심사 자동화 관리칸
                            </div>
                            <div style="font-size:12.5px; color:#495057; margin-top:4px;">
                                등록 대기 <strong><%= stat.getPendingProjects() %>건</strong> ·
                                수정 신청 <strong><%= stat.getEditReqProjects() %>건</strong> ·
                                취소 신청 <strong><%= stat.getCancelReqProjects() %>건</strong>
                                <span style="color:#868e96; margin-left:6px;">(AI 자동 승인 후에도 아래 목록에서 언제든 사후 반려 가능)</span>
                            </div>
                        </div>
                        <div style="display:flex; gap:8px; flex-wrap:wrap;">
						    <button type="button" class="adm-btn adm-btn-sm adm-btn-outline" onclick="switchTab('system','sys-3')">
						        <i class="fa-solid fa-rotate-left"></i> AI 처리 이력 · 원복 보기
						    </button>
						</div>
                    </div>
                </div>

                <div class="adm-card">
                    <!-- 프로젝트 심사 통합 검색 · 필터 바 -->
                    <div style="background:#f8f9fa; border:1px solid #e9ecef; border-radius:10px; padding:16px; margin-bottom:14px;">
                        <div style="display:flex; gap:10px; flex-wrap:wrap; align-items:flex-end;">
                            <div style="flex:1; min-width:220px;">
                                <label style="display:block; font-size:12px; font-weight:800; color:#495057; margin-bottom:5px;">프로젝트 검색</label>
                                <input type="text" id="projSearchInput" class="adm-input" placeholder="프로젝트명, 메이커, ID"
                                       onkeydown="if(event.key==='Enter'){ applyProjFilters(); }" style="width:100%; background:#fff;">
                            </div>
                            <div style="min-width:130px;">
                                <label style="display:block; font-size:12px; font-weight:800; color:#495057; margin-bottom:5px;">카테고리</label>
                                <select id="projCategoryFilter" class="adm-select" style="background:#fff;">
                                    <option value="">전체</option>
                                    <% for (String cat : projCategories) { %>
                                        <option value="<%= esc(cat) %>"><%= esc(cat) %></option>
                                    <% } %>
                                </select>
                            </div>
                            <div style="min-width:250px;">
                                <label style="display:block; font-size:12px; font-weight:800; color:#495057; margin-bottom:5px;">등록일 기간</label>
                                <div style="display:flex; align-items:center; gap:4px;">
                                    <input type="date" id="projDateFrom" class="adm-input" style="background:#fff; padding:6px 8px; width:125px;">
                                    <span style="color:#868e96; font-weight:700;">~</span>
                                    <input type="date" id="projDateTo" class="adm-input" style="background:#fff; padding:6px 8px; width:125px;">
                                </div>
                            </div>
                            <div style="min-width:120px;">
                                <label style="display:block; font-size:12px; font-weight:800; color:#495057; margin-bottom:5px;">요청사항</label>
                                <select id="projReqFilter" class="adm-select" style="background:#fff;">
                                    <option value="">전체</option>
                                    <option value="NEW">등록요청</option>
                                    <option value="EDIT">수정요청</option>
                                    <option value="CANCEL">취소요청</option>
                                </select>
                            </div>
                            <div style="min-width:120px;">
                                <label style="display:block; font-size:12px; font-weight:800; color:#495057; margin-bottom:5px;">심사 상태</label>
                                <select id="projStateFilter" class="adm-select" style="background:#fff;">
                                    <option value="">전체</option>
                                    <option value="승인 대기">승인 대기</option>
                                    <option value="승인 완료">승인 완료</option>
                                    <option value="승인 거부">승인 거부</option>
                                </select>
                            </div>
                            <div style="min-width:160px;">
                                <label style="display:block; font-size:12px; font-weight:800; color:#495057; margin-bottom:5px;">정렬</label>
                                <select id="projSortFilter" class="adm-select" style="background:#fff;">
                                    <option value="DATE_DESC" selected>날짜 최신순</option>
                                    <option value="DATE_ASC">날짜 오래된순</option>
                                    <option value="WAIT_FIRST">승인 대기 우선</option>
                                    <option value="ID_DESC">프로젝트 ID 최신순</option>
                                    <option value="ID_ASC">프로젝트 ID 오래된순</option>
                                </select>
                            </div>
                            <div style="display:flex; gap:6px;">
                                <button type="button" class="adm-btn adm-btn-dark" onclick="applyProjFilters()" style="height:38px; padding:0 16px;">조회</button>
                                <button type="button" class="adm-btn adm-btn-outline" onclick="resetProjFilters()" style="height:38px; padding:0 14px; background:#fff;">초기화</button>
                            </div>
                        </div>
                    </div>
					<!--일괄 승인, 일괄 반려 체크박스 기능 추가-->
                    <div style="display:flex; justify-content:space-between; align-items:center; flex-wrap:wrap; gap:8px; margin-bottom:10px; font-size:13px;">
                        <div style="display:flex; align-items:center; gap:8px;">
                            <strong id="projResultCount" style="color:#191f28;">프로젝트 <%= adminList.size() %>건</strong>
                            <span id="projSelectedCount" style="font-size:12px; color:#00a2a2; font-weight:800;">(선택 0건)</span>
                            <button type="button" class="adm-btn adm-btn-sm adm-btn-green" onclick="runBulkReview('APPROVE')">
                                <i class="fa-solid fa-check"></i> 선택 일괄 승인
                            </button>
                            <button type="button" class="adm-btn adm-btn-sm adm-btn-amber" onclick="runBulkReview('REJECT')">
                                <i class="fa-solid fa-xmark"></i> 선택 일괄 반려
                            </button>
                        </div>
                        <span style="color:#868e96; font-size:12px;">요청사항 버튼을 클릭하면 상세 폼 확인 및 개별 승인·반려가 가능합니다.</span>
                    </div>

                    <div class="adm-table-wrap">
                      <table class="adm-table" id="tbl-proj-1">
                            <thead>
                                <tr>
                                <th style="width:36px; text-align:center;">
                                        <input type="checkbox" id="projCheckAll" onclick="toggleAllProjCheck(this)" title="현재 목록 전체 선택">
                                    </th>
                                    <th>날짜</th>
                                    <th>ID</th>
                                    <th>프로젝트</th>
                                    <th style="text-align:center;">요청사항 (클릭)</th>
                                    <th style="text-align:center;">상태</th>
                                    <th>모금현황</th>
                                </tr>
                            </thead>
                            <tbody>
                                <% if (adminList.isEmpty()) { %>
                                    <tr><td colspan="7" style="text-align:center; padding:32px; color:#868e96;">해당 조건의 프로젝트가 없습니다.</td></tr>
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
                                    String reqBtnStyle = "background:#e7f5ff; color:#1971c2; border:1px solid #a5d8ff;";
                                    if ("EDIT_REQ".equals(st) || "EDIT_ALLOWED".equals(st) || ("APPROVED".equals(st) && isEditRejected)) {
                                        reqType = "수정요청";
                                        reqKey = "EDIT";
                                        reqBtnStyle = "background:#f3f0ff; color:#7950f2; border:1px solid #d0bfff;";
                                    } else if ("CANCEL_REQ".equals(st) || "CANCELED".equals(st) || ("APPROVED".equals(st) && isCancelRejected)) {
                                        reqType = "취소요청";
                                        reqKey = "CANCEL";
                                        reqBtnStyle = "background:#fff5f5; color:#e03131; border:1px solid #ffc9c9;";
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
                                        <td style="text-align:center;">
                                            <input type="checkbox" class="proj-row-chk"
                                                   value="<%= p.getId() %>"
                                                   data-req="<%= reqKey %>"
                                                   onchange="updateBulkSelectionCount()">
                                        </td>
                                        <!-- 1. 날짜 -->
                                        <td style="font-size:12px; color:#6b7684; white-space:nowrap;"><%= esc(regDate) %></td>

                                        <!-- 2. ID -->
                                        <td style="white-space:nowrap;"><strong>#<%= p.getId() %></strong></td>

                                        <!-- 3. 프로젝트 -->
                                        <td>
                                            <a href="Detail.wa?id=<%= p.getId() %>" style="font-weight:800; color:#191f28; text-decoration:none;"><%= esc(p.getTitle()) %></a>
                                            <% if (isDupTitle) { %>
                                                <span class="adm-pill pill-bad" style="margin-left:4px; font-size:10.5px;">중복등록</span>
                                            <% } %>
                                            <% if (hasHistory) { %>
                                                <button type="button" class="adm-btn adm-btn-sm adm-btn-outline"
                                                        style="margin-left:6px; padding:2px 7px; font-size:11px;"
                                                        onclick="toggleProjHistory(<%= p.getId() %>, this)">이력 <%= pHistList.size() %>건 ▾</button>
                                            <% } %>
                                        </td>

                                        <!-- 4. 요청사항 (클릭 시 등록폼/수정폼/취소사유 + 승인·반려 모달 오픈) -->
                                        <td style="white-space:nowrap; text-align:center;">
                                            <button type="button"
                                                    class="adm-btn adm-btn-sm"
                                                    style="<%= reqBtnStyle %> font-weight:800; cursor:pointer;"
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
                                                    onclick="openReviewFormModal(this)">
                                                <%= reqType %> 📋
                                            </button>
                                        </td>

                                        <!-- 5. 상태 (버튼 제거하고 상태 뱃지만 깔끔하게 표시) -->
                                        <td style="white-space:nowrap; text-align:center;">
                                            <span class="adm-pill <%= statePill %>"><%= stateLabel %></span>
                                        </td>

                                        <!-- 6. 모금현황 -->
                                        <td style="white-space:nowrap;">
                                            <div style="font-size:12.5px; color:#00a2a2; font-weight:800;"><%= p.getAchievementRate() %>% · <%= nf.format(p.getTotalAmount()) %>원</div>
                                            <div style="font-size:11.5px; color:#6b7684;">서포터 <%= p.getSupporters() %>명 · <%= p.getRemainingDay() > 0 ? "D-" + p.getRemainingDay() + "일" : "마감" %></div>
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
                                    <tr class="proj-hist-row-<%= p.getId() %>" style="display:none; background:#f8fafc;" data-date="<%= esc(hDateOnly) %>" data-dup="true">
                                        <td></td>
                                        <td style="font-size:12px; color:#868e96; white-space:nowrap;"><%= esc(h[15]) %></td>
                                        <td style="padding-left:14px; color:#868e96; font-size:12px; white-space:nowrap;">↳ #<%= p.getId() %></td>
                                        <td style="font-size:12.5px; color:#495057;"><%= esc(h[5]) %></td>
                                        <td style="white-space:nowrap; text-align:center;"><span class="adm-pill <%= hReqPill %>"><%= hReqType %></span></td>
                                        <td style="white-space:nowrap; text-align:center;">
                                            <span class="adm-pill <%= hStatePill %>"><%= hStateLabel %><%= hBadgeNote %></span>
                                        </td>
                                        <td style="white-space:nowrap; font-size:12px; color:#6b7684;">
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
                <div style="display:flex; gap:8px; flex-wrap:wrap;">
                    <form action="AdminStatusAction.wa" method="post" onsubmit="return confirm('마감·달성 완료 프로젝트를 일괄 정산 승인할까요?');">
                        <input type="hidden" name="cmd" value="AUTO_SETTLE_ALL">
                        <input type="hidden" name="tab" value="finance">
                        <input type="hidden" name="sub" value="fin-1">
                    </form>
                </div>
            </div>
            <div class="adm-sub-tabs">
                <button type="button" class="adm-sub-btn" id="subbtn-fin-1" onclick="switchSub('finance','fin-1')">정산 승인 · 명세서</button>
                <button type="button" class="adm-sub-btn" id="subbtn-fin-3" onclick="switchSub('finance','fin-3')">프로젝트별 구매이력</button>
                <button type="button" class="adm-sub-btn" id="subbtn-fin-4" onclick="switchSub('finance','fin-4')">
                    이상 거래(FDS)
                    <% if (!anomalyOrders.isEmpty()) { %>
                        <span class="adm-pill pill-bad" style="margin-left:4px;"><%= anomalyOrders.size() %></span>
                    <% } %>
                </button>
            </div>

            <!-- 정산 승인 · 명세서 통합 -->
            <div class="adm-sub-panel" id="sub-fin-1">
                <div class="adm-kpi-grid">
                    <div class="adm-kpi"><div class="adm-kpi-label">전체 정산 대상 펀딩액</div><div class="adm-kpi-val"><%= nf.format(stat.getTotalGmv()) %>원</div></div>
                    <div class="adm-kpi"><div class="adm-kpi-label">플랫폼 수수료 수익 (20%)</div><div class="adm-kpi-val" style="color:#3182f6;"><%= nf.format(stat.getPlatformFee()) %>원</div></div>
                    <div class="adm-kpi"><div class="adm-kpi-label">메이커 지급 예정·완료액 (80%)</div><div class="adm-kpi-val" style="color:#0ca678;"><%= nf.format(stat.getMakerSettlement()) %>원</div></div>
                </div>
                <%@ include file="includes/admin_settlement_list.jspf" %>
            </div>

            <%@ include file="includes/admin_purchase_history.jspf" %>

<!-- 이상 거래(FDS) 모니터링 -->
            <div class="adm-sub-panel" id="sub-fin-4">
                <div class="adm-card">
                    <div class="adm-card-head">
                        <h3 class="adm-card-title">🚨 AI 이상 거래(FDS) 자동 탐지 목록</h3>
                        <span class="adm-pill pill-bad">50만 원↑ 고액 · 3건↑ 반복 · 취소/환불 자동 감지</span>
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead><tr><th>주문번호</th><th>위험 태그</th><th>서포터</th><th>프로젝트</th><th>결제금액</th><th>일시</th><th>조치</th></tr></thead>
                            <tbody>
                                <% if (anomalyOrders.isEmpty()) { %>
                                    <tr><td colspan="7" style="text-align:center; padding:28px; color:#087f5b;">현재 이상 거래로 감지된 위험 주문이 없습니다.</td></tr>
                                <% } else { for (String[] a : anomalyOrders) { %>
                                    <tr>
                                        <td>#<%= a[0] %></td>
                                        <td><span class="adm-pill pill-bad"><%= esc(a[7]) %></span></td>
                                        <td><strong><%= esc(a[2]) %></strong> (<%= esc(a[1]) %>)</td>
                                        <td><%= esc(a[3]) %></td>
                                        <td style="font-weight:900; color:#c92a2a;"><%= nf.format(parseLongSafe(a[4])) %>원</td>
                                        <td style="font-size:12px; color:#6b7684;"><%= esc(a[6]) %></td>
                                        <td>
                                            <form action="AdminStatusAction.wa" method="post">
                                                <input type="hidden" name="cmd" value="ORDER_STATUS">
                                                <input type="hidden" name="tab" value="finance">
                                                <input type="hidden" name="sub" value="fin-4">
                                                <input type="hidden" name="orderId" value="<%= a[0] %>">
                                                <input type="hidden" name="payStatus" value="REFUNDED">
                                                <button type="submit" class="adm-btn adm-btn-sm adm-btn-red">결제 보류/환불</button>
                                            </form>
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
                <button type="button" class="adm-sub-btn" id="subbtn-crm-1" onclick="switchSub('crm','crm-1')">서포터 목록 (<%= memberList.size() %>)</button>
                <button type="button" class="adm-sub-btn" id="subbtn-crm-2" onclick="switchSub('crm','crm-2')">메이커 현황 (<%= makerList.size() %>)</button>
                <button type="button" class="adm-sub-btn" id="subbtn-crm-4" onclick="switchSub('crm','crm-4')">악성 유저 제재</button>
                <% if (canViewWithdrawn) { %>
                    <a class="adm-sub-btn" id="subbtn-crm-5" href="Admin.wa?tab=crm&amp;sub=crm-5">탈퇴유저</a>
                <% } %>
            </div>

            <!-- 서포터 목록 -->
            <div class="adm-sub-panel" id="sub-crm-1">
                <div class="adm-card">
                    <div class="adm-toolbar">
                        <h3 class="adm-card-title">전체 서포터 목록 (<%= memberList.size() %>명)</h3>
                        <div class="adm-member-search">
                            <input type="search" class="adm-search" id="supporter-search" aria-label="서포터 아이디 또는 이름" placeholder="아이디, 이름 검색" oninput="filterTable('tbl-crm-1', this.value)">
                            <% if (canViewWithdrawn) { %>
                                <a class="adm-btn adm-btn-sm adm-btn-outline" id="withdrawn-search-link" href="Admin.wa?tab=crm&amp;sub=crm-5">탈퇴유저에서 찾기</a>
                            <% } %>
                        </div>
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
                                        <td style="font-weight:800; color:#00a2a2;"><%= nf.format(spent) %>원</td>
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
                    <div class="adm-card-head"><h3 class="adm-card-title">입점 메이커별 성과 현황 (<%= makerList.size() %>팀)</h3></div>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead><tr><th>메이커명</th><th>등록 프로젝트</th><th>누적 모금액</th><th>평균 달성률</th><th>총 서포터</th></tr></thead>
                            <tbody>
                                <% for (String[] mk : makerList) { %>
                                    <tr>
                                        <td><strong><%= esc(mk[0]) %></strong></td>
                                        <td><%= mk[1] %>건</td>
                                        <td style="font-weight:800; color:#3182f6;"><%= nf.format(parseLongSafe(mk[2])) %>원</td>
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
                    <div class="adm-card-head"><h3 class="adm-card-title">회원 계정 상태 제어 (정상 / 일시정지 / 영구제재)</h3></div>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead><tr><th>회원</th><th>현재 상태</th><th>제재 / 해제 조치</th></tr></thead>
                            <tbody>
                                <% for (String[] m : memberList) {
                                    String stPill = "ACTIVE".equals(m[3]) ? "pill-ok" : ("SUSPENDED".equals(m[3]) ? "pill-warn" : "pill-bad");
                                %>
                                    <tr>
                                        <td><strong><%= esc(m[1]) %></strong> (<%= esc(m[0]) %>)</td>
                                        <td><span class="adm-pill <%= stPill %>"><%= esc(m[3]) %></span></td>
                                        <td>
                                            <form action="AdminStatusAction.wa" method="post" style="display:flex; gap:6px;">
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
                    <div class="adm-toolbar">
                        <h3 class="adm-card-title">탈퇴유저 목록</h3>
                        <form method="get" action="Admin.wa" class="adm-member-search">
                            <input type="hidden" name="tab" value="crm">
                            <input type="hidden" name="sub" value="crm-5">
                            <input type="search" name="withdrawnKeyword" class="adm-search" value="<%= esc(withdrawnKeyword) %>" maxlength="100" aria-label="탈퇴유저 아이디 또는 이름" placeholder="아이디, 이름 검색">
                            <button type="submit" class="adm-btn adm-btn-dark">검색</button>
                        </form>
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
                <form action="AdminStatusAction.wa" method="post" onsubmit="return confirm('답변 대기 중인 모든 1:1 문의에 AI 답변을 일괄 등록할까요?');">
                    <input type="hidden" name="cmd" value="AUTO_CS_ANSWER_ALL">
                    <input type="hidden" name="tab" value="cs">
                    <input type="hidden" name="sub" value="cs-1">
                </form>
            </div>
            <div class="adm-sub-tabs">
                <button type="button" class="adm-sub-btn" id="subbtn-cs-1" onclick="switchSub('cs','cs-1')">1:1 문의 (AI 답변)</button>
                <button type="button" class="adm-sub-btn" id="subbtn-cs-2" onclick="switchSub('cs','cs-2')">리뷰 관리</button>
                <button type="button" class="adm-sub-btn" id="subbtn-cs-3" onclick="switchSub('cs','cs-3')">공지 · FAQ</button>
                <button type="button" class="adm-sub-btn" id="subbtn-cs-4" onclick="switchSub('cs','cs-4')">신고 · 분쟁 조정</button>
            </div>

            <!-- 1:1 문의 -->
            <div class="adm-sub-panel" id="sub-cs-1">
                <% if (qnaLogs.isEmpty()) { %>
                    <div class="adm-card" style="text-align:center; color:#868e96; padding:28px;">접수된 1:1 문의가 없습니다.</div>
                <% } else { for (String[] q : qnaLogs) {
                    boolean waiting = "WAITING".equalsIgnoreCase(q[7]);
                %>
                    <div class="adm-card">
                        <div class="adm-card-head">
                            <div>
                                <span class="adm-pill <%= waiting ? "pill-warn" : "pill-ok" %>"><%= waiting ? "답변 대기" : "답변 완료" %></span>
                                <span class="adm-pill pill-gray"><%= esc(q[1]) %></span>
                                <strong style="margin-left:6px;"><%= esc(q[4]) %></strong>
                            </div>
                            <span style="font-size:12px; color:#6b7684;"><%= esc(q[3]) %>(<%= esc(q[2]) %>) · <%= esc(q[8]) %></span>
                        </div>
                        <p style="margin:0 0 12px; font-size:13.5px; color:#333d4b; line-height:1.5;"><%= esc(q[5]) %></p>

                        <form action="AdminStatusAction.wa" method="post">
                            <input type="hidden" name="cmd" value="QNA_ANSWER">
                            <input type="hidden" name="tab" value="cs">
                            <input type="hidden" name="sub" value="cs-1">
                            <input type="hidden" name="qnaId" value="<%= q[0] %>">
                            <textarea name="answer" id="qna-ans-<%= q[0] %>" class="adm-textarea" placeholder="답변을 입력하거나 우측 [AI 답변 자동 작성] 버튼을 누르세요."><%= esc(q[6]) %></textarea>
                            <div style="display:flex; justify-content:flex-end; gap:8px; margin-top:8px;">
                                <button type="button" class="adm-btn adm-btn-sm adm-btn-purple"
                                        data-qid="<%= q[0] %>"
                                        data-cat="<%= esc(q[1]) %>"
                                        data-title="<%= esc(q[4]) %>"
                                        data-content="<%= esc(q[5]) %>"
                                        onclick="requestAiCsDraft(this)">
                                    <i class="fa-solid fa-wand-magic-sparkles"></i> AI 답변 자동 작성
                                </button>
                                <button type="submit" class="adm-btn adm-btn-sm adm-btn-blue">답변 등록</button>
                            </div>
                        </form>
                    </div>
                <% }} %>
            </div>

            <!-- 리뷰 관리 -->
            <div class="adm-sub-panel" id="sub-cs-2">
                <div class="adm-card">
                    <div class="adm-toolbar">
                        <h3 class="adm-card-title">서포터 리뷰 · 프로젝트 댓글 통합 관리 (<%= commentLogs.size() %>건)</h3>
                        <input type="text" class="adm-search" placeholder="🔍 작성자, 내용 검색..." oninput="filterTable('tbl-cs-2', this.value)">
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table" id="tbl-cs-2">
                            <thead><tr><th>별점</th><th>작성자</th><th>대상 프로젝트</th><th>내용</th><th>일시</th><th>삭제</th></tr></thead>
                            <tbody>
                                <% for (String[] c : commentLogs) {
                                    int star = parseIntSafe(c[5]);
                                %>
                                    <tr>
                                        <td><span class="adm-pill <%= star <= 2 ? "pill-bad" : "pill-ok" %>">★ <%= star %>점</span></td>
                                        <td><strong><%= esc(c[4]) %></strong> (<%= esc(c[3]) %>)</td>
                                        <td><%= esc(c[2]) %></td>
                                        <td><%= esc(c[6]) %></td>
                                        <td style="font-size:12px; color:#6b7684; white-space:nowrap;"><%= esc(c[7]) %></td>
                                        <td>
                                            <form action="AdminStatusAction.wa" method="post" onsubmit="return confirm('이 리뷰를 삭제할까요?');">
                                                <input type="hidden" name="cmd" value="COMMENT_DELETE">
                                                <input type="hidden" name="tab" value="cs">
                                                <input type="hidden" name="sub" value="cs-2">
                                                <input type="hidden" name="commentId" value="<%= c[0] %>">
                                                <button type="submit" class="adm-btn adm-btn-sm adm-btn-red">삭제</button>
                                            </form>
                                        </td>
                                    </tr>
                                <% } %>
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
                        <div class="adm-form-grid" style="margin-bottom:10px;">
                            <div>
                                <select name="noticeType" class="adm-select">
                                    <option value="NOTICE">공지사항</option>
                                    <option value="FAQ">자주 묻는 질문 (FAQ)</option>
                                </select>
                            </div>
                            <div style="grid-column: span 2;">
                                <input type="text" name="title" class="adm-input" placeholder="공지 또는 FAQ 제목을 입력하세요" required>
                            </div>
                            <div>
                                <label style="font-size:13px; font-weight:700;"><input type="checkbox" name="isPinned" value="1"> 상단 고정</label>
                            </div>
                        </div>
                        <textarea name="content" class="adm-textarea" placeholder="상세 내용을 입력하세요" required></textarea>
                        <div style="margin-top:8px; text-align:right;">
                            <button type="submit" class="adm-btn adm-btn-blue">공지/FAQ 등록</button>
                        </div>
                    </form>
                </div>

                <div class="adm-card">
                    <div class="adm-card-head"><h3 class="adm-card-title">등록된 공지 · FAQ 목록</h3></div>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead><tr><th>구분</th><th>제목 / 내용</th><th>등록일</th><th>관리</th></tr></thead>
                            <tbody>
                                <% for (String[] n : noticeList) { %>
                                    <tr>
                                        <td>
                                            <span class="adm-pill <%= "NOTICE".equals(n[1]) ? "pill-info" : "pill-purple" %>"><%= esc(n[1]) %></span>
                                            <% if ("1".equals(n[4])) { %><span class="adm-pill pill-warn">고정</span><% } %>
                                        </td>
                                        <td><strong><%= esc(n[2]) %></strong><div style="font-size:12px; color:#6b7684; margin-top:3px;"><%= esc(n[3]) %></div></td>
                                        <td style="font-size:12px; color:#6b7684; white-space:nowrap;"><%= esc(n[5]) %></td>
                                        <td>
                                            <form action="AdminStatusAction.wa" method="post" onsubmit="return confirm('삭제할까요?');">
                                                <input type="hidden" name="cmd" value="NOTICE_DELETE">
                                                <input type="hidden" name="tab" value="cs">
                                                <input type="hidden" name="sub" value="cs-3">
                                                <input type="hidden" name="noticeId" value="<%= n[0] %>">
                                                <button type="submit" class="adm-btn adm-btn-sm adm-btn-red">삭제</button>
                                            </form>
                                        </td>
                                    </tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <!-- 분쟁 조정 -->
            <div class="adm-sub-panel" id="sub-cs-4">
            <!-- 신고 접수 · 답변 관리 (1:1 문의와 동일 방식) -->
                <div class="adm-card" style="margin-bottom:16px;">
                    <div class="adm-card-head">
                        <h3 class="adm-card-title">🚨 신고 접수 · 답변 관리 (<%= reportLogs.size() %>건)</h3>
                        <span class="adm-pill pill-bad">신고 접수 내역 직접 답변</span>
                    </div>
                    <% if (reportLogs.isEmpty()) { %>
                        <div style="text-align:center; color:#868e96; padding:24px;">접수된 신고 내역이 없습니다.</div>
                    <% } else { for (String[] r : reportLogs) {
                        boolean rWaiting = "WAITING".equalsIgnoreCase(r[7]);
                    %>
                        <div style="border:1px solid #e9ecef; border-radius:10px; padding:16px; margin-bottom:12px; background:#fff;">
                            <div class="adm-card-head" style="margin-bottom:8px;">
                                <div>
                                    <span class="adm-pill <%= rWaiting ? "pill-warn" : "pill-ok" %>"><%= rWaiting ? "답변 대기" : "답변 완료" %></span>
                                    <span class="adm-pill pill-bad"><%= esc(r[1]) %></span>
                                    <strong style="margin-left:6px;"><%= esc(r[4]) %></strong>
                                </div>
                                <span style="font-size:12px; color:#6b7684;">신고자: <%= esc(r[3]) %>(<%= esc(r[2]) %>) · <%= esc(r[8]) %></span>
                            </div>
                            <p style="margin:0 0 12px; font-size:13.5px; color:#333d4b; line-height:1.5; white-space:pre-line;"><%= esc(r[5]) %></p>

                            <form action="AdminStatusAction.wa" method="post">
                                <input type="hidden" name="cmd" value="REPORT_ANSWER">
                                <input type="hidden" name="tab" value="cs">
                                <input type="hidden" name="sub" value="cs-4">
                                <input type="hidden" name="reportId" value="<%= r[0] %>">
                                <textarea name="answer" id="qna-ans-rep-<%= r[0] %>" class="adm-textarea" placeholder="신고 처리 결과 및 답변을 입력하세요."><%= esc(r[6]) %></textarea>
                                <div style="display:flex; justify-content:flex-end; gap:8px; margin-top:8px;">
                                    <button type="button" class="adm-btn adm-btn-sm adm-btn-purple"
                                            data-qid="rep-<%= r[0] %>"
                                            data-cat="<%= esc(r[1]) %>"
                                            data-title="<%= esc(r[4]) %>"
                                            data-content="<%= esc(r[5]) %>"
                                            onclick="requestAiCsDraft(this)">
                                        <i class="fa-solid fa-wand-magic-sparkles"></i> AI 답변 자동 작성
                                    </button>
                                    <button type="submit" class="adm-btn adm-btn-sm adm-btn-blue">답변 등록</button>
                                </div>
                            </form>
                        </div>
                    <% }} %>
                </div>
                <div class="adm-card">
                    <div class="adm-card-head">
                        <h3 class="adm-card-title">⚖️ 분쟁 · 불만 우선 처리 센터</h3>
                        <span class="adm-pill pill-bad">저평점(1~2점) 리뷰 + 미처리 문의 자동 추출</span>
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead><tr><th>유형</th><th>작성자</th><th>대상</th><th>내용 요약</th><th>일시</th><th>빠른 이동</th></tr></thead>
                            <tbody>
                                <% if (disputeList.isEmpty()) { %>
                                    <tr><td colspan="6" style="text-align:center; padding:28px; color:#087f5b;">현재 긴급 분쟁·불만 건이 없습니다.</td></tr>
                                <% } else { for (String[] d : disputeList) {
                                    boolean isLow = "LOW_RATING".equals(d[0]);
                                %>
                                    <tr>
                                        <td><span class="adm-pill <%= isLow ? "pill-bad" : "pill-warn" %>"><%= isLow ? "저평점 불만" : "미답변 문의" %></span></td>
                                        <td><%= esc(d[2]) %></td>
                                        <td><%= esc(d[3]) %></td>
                                        <td><%= esc(d[4]) %></td>
                                        <td style="font-size:12px; color:#6b7684;"><%= esc(d[5]) %></td>
                                        <td>
                                            <button type="button" class="adm-btn adm-btn-sm adm-btn-outline"
                                                    onclick="switchSub('cs','<%= isLow ? "cs-2" : "cs-1" %>')">바로 처리</button>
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
                <button type="button" class="adm-btn adm-btn-outline" onclick="window.location.reload()">새로고침</button>
            </div>
            <div class="adm-sub-tabs">
                <button type="button" class="adm-sub-btn" id="subbtn-dash-1" onclick="switchSub('dashboard','dash-1')">종합 현황 · 운영 브리핑</button>
                <button type="button" class="adm-sub-btn" id="subbtn-dash-2" onclick="switchSub('dashboard','dash-2')">기간별 실적</button>
                <button type="button" class="adm-sub-btn" id="subbtn-dash-3" onclick="switchSub('dashboard','dash-3')">프로젝트별 성과</button>
            </div>

            <!-- 종합 현황 · 운영 브리핑 -->
            <div class="adm-sub-panel" id="sub-dash-1">
                <% if (overview == null) { %>
                    <div class="adm-card adm-analytics-error" role="alert">
                        <h3 class="adm-card-title">종합 현황 집계 실패</h3>
                        <p>데이터를 조회하지 못했습니다. 실제 0건과 다르므로 새로고침 후 다시 확인해 주세요.</p>
                    </div>
                <% } else { %>
                    <div class="adm-card">
                        <div class="adm-card-head">
                            <h3 class="adm-card-title">핵심 성과</h3>
                            <span class="adm-pill pill-info">전체 기간 · 현재 상태 기준</span>
                        </div>
                        <p class="adm-chart-note">집계 기준 시각 <%= esc(overview.getAggregatedAt()) %> (KST)</p>
                        <div class="adm-kpi-grid adm-overview-grid">
                            <div class="adm-kpi adm-overview-metric adm-metric-success">
                                <div class="adm-kpi-label">유효 펀딩 신청액</div>
                                <div class="adm-kpi-val"><%= nf.format(overview.getApplicationAmount()) %>원</div>
                                <div class="adm-kpi-sub">예약·처리·미확인·정상 결제 <%= nf.format(overview.getApplicationOrders()) %>건</div>
                            </div>
                            <div class="adm-kpi adm-overview-metric adm-metric-success">
                                <div class="adm-kpi-label">결제 성공액</div>
                                <div class="adm-kpi-val"><%= nf.format(overview.getPaymentAmount()) %>원</div>
                                <div class="adm-kpi-sub">정상 결제 <%= nf.format(overview.getSuccessfulOrders()) %>건 / 전체 주문 <%= nf.format(overview.getTotalOrders()) %>건</div>
                            </div>
                            <div class="adm-kpi adm-overview-metric">
                                <div class="adm-kpi-label">예상 플랫폼 수수료 (20%)</div>
                                <div class="adm-kpi-val"><%= nf.format(overview.getPlatformFee()) %>원</div>
                                <div class="adm-kpi-sub">예상 메이커 정산액 <%= nf.format(overview.getMakerSettlement()) %>원</div>
                            </div>
                            <div class="adm-kpi adm-overview-metric adm-metric-success">
                                <div class="adm-kpi-label">펀딩 성공률</div>
                                <div class="adm-kpi-val"><%= overview.getDecidedProjects() > 0 ? String.format(Locale.KOREA, "%.1f%%", overview.getFundingSuccessRate()) : "—" %></div>
                                <div class="adm-kpi-sub">현재 승인 상태의 마감 판정 중 성공 <%= nf.format(overview.getSuccessfulProjects()) %>건 / 실패 <%= nf.format(overview.getFailedProjects()) %>건</div>
                            </div>
                        </div>
                        <div class="adm-kpi-sub">유효 신청액은 취소·환불·실패를 제외한 현재 주문 금액입니다. 펀딩 성공률은 현재 승인 상태의 마감 판정 기준으로, 수정·취소·반려 등의 상태는 제외하며 결제 성공률과 다릅니다. <button type="button" class="adm-btn adm-btn-sm adm-btn-outline" onclick="switchSub('dashboard','dash-2')">기간별 실적 보기</button></div>
                    </div>

                    <div class="adm-card adm-overview-attention">
                        <div class="adm-card-head">
                            <h3 class="adm-card-title">운영 확인 필요</h3>
                            <% boolean needsAttention = overview.getBillingUnknown() > 0 || overview.getEditRequests() > 0 || overview.getCancelRequests() > 0 || overview.getWaitingQnaCount() > 0; %>
                            <span class="adm-pill <%= needsAttention ? "pill-warn" : "pill-ok" %>"><%= needsAttention ? "확인할 업무 있음" : "해당 확인 업무 0건" %></span>
                        </div>
                        <div class="adm-kpi-grid adm-overview-grid">
                            <div class="adm-kpi adm-overview-metric <%= overview.getBillingUnknown() > 0 ? "adm-metric-risk" : "" %>">
                                <div class="adm-kpi-label">결제 결과 미확인</div>
                                <div class="adm-kpi-val"><%= nf.format(overview.getBillingUnknown()) %>건</div>
                                <div class="adm-kpi-sub">UNKNOWN 상태 주문 · 실패 상태 <%= overview.getBillingFailed() %>건</div>
                                <button type="button" class="adm-btn adm-btn-sm adm-btn-outline adm-overview-link" onclick="AdminDashboardCharts.openFinance('확인 필요')">확인 필요 주문</button>
                            </div>
                            <div class="adm-kpi adm-overview-metric <%= overview.getAffectedEditRequests() > 0 ? "adm-metric-risk" : overview.getEditRequests() > 0 ? "adm-metric-pending" : "" %>">
                                <div class="adm-kpi-label">프로젝트 수정 신청</div>
                                <div class="adm-kpi-val"><%= nf.format(overview.getEditRequests()) %>건</div>
                                <div class="adm-kpi-sub">영향 주문 포함 <%= overview.getAffectedEditRequests() %>건 · 예약/미확정 포함 <%= overview.getUnresolvedEditRequests() %>건</div>
                                <a class="adm-btn adm-btn-sm adm-btn-outline adm-overview-link" href="Admin.wa?tab=projects&sub=proj-1&filter=EDIT_REQ">수정 신청 확인</a>
                            </div>
                            <div class="adm-kpi adm-overview-metric <%= overview.getAffectedCancelRequests() > 0 ? "adm-metric-risk" : overview.getCancelRequests() > 0 ? "adm-metric-pending" : "" %>">
                                <div class="adm-kpi-label">프로젝트 취소 신청</div>
                                <div class="adm-kpi-val"><%= nf.format(overview.getCancelRequests()) %>건</div>
                                <div class="adm-kpi-sub">영향 주문 포함 <%= overview.getAffectedCancelRequests() %>건 · 예약/미확정 포함 <%= overview.getUnresolvedCancelRequests() %>건</div>
                                <a class="adm-btn adm-btn-sm adm-btn-outline adm-overview-link" href="Admin.wa?tab=projects&sub=proj-1&filter=CANCEL_REQ">취소 신청 확인</a>
                            </div>
                            <div class="adm-kpi adm-overview-metric <%= overview.getWaitingQnaCount() > 0 ? "adm-metric-pending" : "" %>">
                                <div class="adm-kpi-label">미답변 고객 문의</div>
                                <div class="adm-kpi-val"><%= nf.format(overview.getWaitingQnaCount()) %>건</div>
                                <div class="adm-kpi-sub">WAITING 상태의 1:1 문의</div>
                                <button type="button" class="adm-btn adm-btn-sm adm-btn-outline adm-overview-link" onclick="switchTab('cs','cs-1')">문의 확인</button>
                            </div>
                        </div>
                        <div class="adm-kpi-sub">영향 주문은 정상 결제·예약·미확정 상태 주문을 뜻합니다. 각 신청 건수는 프로젝트 단위이며 예약/미확정 포함은 그 일부입니다. 확인 필요 목록에는 UNKNOWN 외 기타 상태도 포함될 수 있습니다. 주문 원장은 최근 최대 200건 내 상태별 필터 결과이므로 전체 집계와 다를 수 있습니다.</div>
                    </div>

                    <div class="adm-card">
                        <div class="adm-card-head"><h3 class="adm-card-title">운영 흐름 현황</h3></div>
                        <div class="adm-kpi-grid adm-overview-grid">
                            <div class="adm-kpi adm-overview-metric <%= overview.getPendingProjects() + overview.getEditRequests() > 0 ? "adm-metric-pending" : "" %>">
                                <div class="adm-kpi-label">01. 심사 대기</div>
                                <div class="adm-kpi-val"><%= nf.format(overview.getPendingProjects() + overview.getEditRequests()) %>건</div>
                                <div class="adm-kpi-sub">신규 <a href="Admin.wa?tab=projects&sub=proj-1&filter=PENDING"><%= overview.getPendingProjects() %>건</a> · 수정 <a href="Admin.wa?tab=projects&sub=proj-1&filter=EDIT_REQ"><%= overview.getEditRequests() %>건</a></div>
                            </div>
                            <div class="adm-kpi adm-overview-metric adm-metric-success">
                                <div class="adm-kpi-label">02. 모집 진행</div>
                                <div class="adm-kpi-val"><%= nf.format(overview.getRecruitingProjects()) %>건</div>
                                <div class="adm-kpi-sub">마감 판정 대기 <%= nf.format(overview.getAwaitingClosure()) %>건</div>
                            </div>
                            <div class="adm-kpi adm-overview-metric <%= overview.getBillingPending() + overview.getBillingProcessing() > 0 ? "adm-metric-pending" : "" %>">
                                <div class="adm-kpi-label">03. 결제 처리</div>
                                <div class="adm-kpi-val"><%= nf.format(overview.getBillingPending() + overview.getBillingProcessing()) %>건</div>
                                <div class="adm-kpi-sub">마감 성공 후 대기 <%= overview.getBillingPending() %>건 · 처리 중 <%= overview.getBillingProcessing() %>건</div>
                                <div class="adm-overview-actions"><button type="button" class="adm-btn adm-btn-sm adm-btn-outline" onclick="AdminDashboardCharts.openFinance('결제 예약')">예약 전체</button><button type="button" class="adm-btn adm-btn-sm adm-btn-outline" onclick="AdminDashboardCharts.openFinance('청구 중')">청구 중</button></div>
                            </div>
                            <div class="adm-kpi adm-overview-metric <%= overview.getSettlementReviewProjects() > 0 ? "adm-metric-pending" : "" %>">
                                <div class="adm-kpi-label">04. 정산 검토 대기</div>
                                <div class="adm-kpi-val"><%= nf.format(overview.getSettlementReviewProjects()) %>건</div>
                                <div class="adm-kpi-sub">성공 마감 · 정상 결제 있음 · 미확정 결제 없음</div>
                                <button type="button" class="adm-btn adm-btn-sm adm-btn-outline adm-overview-link" onclick="switchTab('finance','fin-1')">정산 내역 확인</button>
                            </div>
                        </div>
                        <div class="adm-kpi-sub">심사·모집·정산은 프로젝트 건수, 결제 처리는 주문 건수입니다. 각 단계는 업무 관제용 상태이며 단순 합산하지 않습니다.</div>
                    </div>

                    <article class="adm-card adm-chart-card" data-admin-chart="projects">
                        <div class="adm-card-head">
                            <h3 class="adm-card-title">프로젝트 진행 현황</h3>
                            <div class="adm-chart-actions"><span class="adm-pill pill-info">현재 상태</span><button type="button" class="adm-btn adm-btn-sm adm-btn-outline" data-chart-expand="projects" disabled><i class="fa-solid fa-expand"></i> 확대</button></div>
                        </div>
                        <p class="adm-chart-note">심사 상태 우선 분류 · 승인 프로젝트는 모집/마감 판정 기준. 기간 선택과 무관합니다.</p>
                        <p class="adm-chart-message" data-chart-message role="status">차트를 불러오는 중입니다.</p>
                        <div class="adm-chart-viewport" data-chart-viewport hidden><div class="adm-chart-canvas" data-chart-canvas><canvas role="img" aria-label="현재 진행 단계별 프로젝트 수"></canvas></div></div>
                    </article>

                    <details class="adm-card adm-analytics-details">
                        <summary><span class="adm-card-title">참고 지표 및 운영 신호</span><span class="adm-kpi-sub">누적 기록 · 자세히 보기</span></summary>
                        <div class="adm-kpi-grid adm-overview-grid">
                            <div class="adm-kpi adm-overview-metric">
                                <div class="adm-kpi-label">이상거래 규칙 감지 주문</div>
                                <div class="adm-kpi-val"><%= nf.format(overview.getAnomalySignals()) %>건</div>
                                <button type="button" class="adm-btn adm-btn-sm adm-btn-outline adm-overview-link" onclick="switchTab('finance','fin-4')">참고 목록 (최대 100건)</button>
                            </div>
                            <div class="adm-kpi adm-overview-metric">
                                <div class="adm-kpi-label">저평점 리뷰 (1~2점)</div>
                                <div class="adm-kpi-val"><%= nf.format(overview.getLowRatingSignals()) %>건</div>
                                <button type="button" class="adm-btn adm-btn-sm adm-btn-outline adm-overview-link" onclick="switchTab('cs','cs-4')">참고 목록 (최대 30건)</button>
                            </div>
                            <div class="adm-kpi adm-overview-metric">
                                <div class="adm-kpi-label">환불 상태 / 취소 상태 주문</div>
                                <div class="adm-kpi-val"><%= nf.format(overview.getRefundStateOrders()) %> / <%= nf.format(overview.getCanceledOrders()) %>건</div>
                                <div class="adm-kpi-sub">환불 상태 금액 <%= nf.format(overview.getRefundStateAmount()) %>원</div>
                                <div class="adm-kpi-sub">결제 완료일 기록 있음 <%= nf.format(overview.getRefundWithPaidAtOrders()) %>건 · <%= nf.format(overview.getRefundWithPaidAtAmount()) %>원</div>
                                <div class="adm-kpi-sub">결제 완료일 미기록 <%= nf.format(overview.getRefundWithoutPaidAtOrders()) %>건 · <%= nf.format(overview.getRefundWithoutPaidAtAmount()) %>원</div>
                            </div>
                            <div class="adm-kpi adm-overview-metric">
                                <div class="adm-kpi-label">조회 대비 정상 결제 비율</div>
                                <div class="adm-kpi-val"><%= overview.getPaymentViewRatio() == null ? "—" : String.format(Locale.KOREA, "%.2f%%", overview.getPaymentViewRatio()) %></div>
                                <div class="adm-kpi-sub">상세페이지 조회 <%= nf.format(overview.getViews()) %>회</div>
                                <button type="button" class="adm-btn adm-btn-sm adm-btn-outline adm-overview-link" onclick="switchSub('dashboard','dash-2')">상세 통계</button>
                            </div>
                        </div>
                        <div class="adm-kpi-sub">감지 주문과 저평점 리뷰는 기존 참고 규칙의 누적 기록이며 확정된 이상거래나 미처리 업무가 아닙니다. 환불 상태에는 예약 취소가 포함될 수 있습니다. 결제 완료일 미기록은 미결제의 확증이 아니며, 완료일 기록 유무만으로 실제 환불 완료액을 산정할 수 없습니다.</div>
                    </details>
                <% } %>

                <!-- AI 오늘의 운영 브리핑 -->
                <div class="adm-card">
                    <div class="adm-card-head">
                        <h3 class="adm-card-title">오늘의 운영 브리핑</h3>
                        <span class="adm-pill <%= overview != null ? "pill-ok" : "pill-warn" %>"><%= overview != null ? "DB 집계 기반 요약" : "조회 실패" %></span>
                    </div>
                    <ul class="adm-brief-list" id="aiBriefingList">
                        <% if (aiBriefing.isEmpty()) { %><li>표시할 브리핑이 없습니다.</li><% } %>
                        <% for (String line : aiBriefing) { %>
                            <li><%= esc(line) %></li>
                        <% } %>
                    </ul>
                </div>

                <!-- 자동화 스위치 설정 (VIP 스위치 제외) -->
                <%
                    int overviewAutoCount = 0, overviewAutoOn = 0;
                    for (Map.Entry<String, String[]> entry : autoConfigs.entrySet()) {
                        if ("GEMINI_API_KEY".equals(entry.getKey()) || "AUTO_VIP_REWARD".equals(entry.getKey()) || "ALERT_EMAIL".equals(entry.getKey())) continue;
                        overviewAutoCount++;
                        if ("ON".equalsIgnoreCase(entry.getValue()[0])) overviewAutoOn++;
                    }
                %>
                <details class="adm-card adm-analytics-details">
                    <summary>
                        <span class="adm-card-title">자동화 오토파일럿 설정 상태</span>
                        <span class="adm-pill pill-info"><%= overviewAutoCount > 0 ? "설정 ON " + overviewAutoOn + " / " + overviewAutoCount + "개" : "조회 결과 없음" %></span>
                    </summary>
                    <p class="adm-kpi-sub" style="margin-bottom:12px;">ON/OFF는 저장된 설정이며 실제 실행 성공 여부를 보장하지 않습니다.</p>
                    <div class="adm-switch-grid">
                        <% for (Map.Entry<String, String[]> entry : autoConfigs.entrySet()) {
                            String key = entry.getKey();
                            if ("GEMINI_API_KEY".equals(key) || "AUTO_VIP_REWARD".equals(key) || "ALERT_EMAIL".equals(key)) continue;
                            String val = entry.getValue()[0];
                            String label = entry.getValue()[1];
                            String desc = entry.getValue()[2];
                            boolean on = "ON".equalsIgnoreCase(val);
                        %>
                            <div class="adm-switch-card <%= on ? "is-on" : "" %>">
                                <div>
                                    <div class="adm-switch-title"><%= esc(label) %></div>
                                    <div class="adm-switch-desc"><%= esc(desc) %></div>
                                </div>
                                <form action="AdminStatusAction.wa" method="post">
                                    <input type="hidden" name="cmd" value="TOGGLE_AUTO">
                                    <input type="hidden" name="tab" value="dashboard">
                                    <input type="hidden" name="sub" value="dash-1">
                                    <input type="hidden" name="configKey" value="<%= esc(key) %>">
                                    <input type="hidden" name="configVal" value="<%= on ? "OFF" : "ON" %>">
                                    <button type="submit" class="adm-btn adm-btn-sm <%= on ? "adm-btn-mint" : "adm-btn-outline" %>">
                                        <%= on ? "자동 ON" : "수동 OFF" %>
                                    </button>
                                </form>
                            </div>
                        <% } %>
                    </div>
                </details>
                <details class="adm-card adm-analytics-details">
                    <summary><span class="adm-card-title">카테고리별 전체 성과 요약</span><span class="adm-pill pill-info">전체 기간 · 현재 상태</span></summary>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead><tr><th>카테고리</th><th>프로젝트 수</th><th>등록 모금액</th><th>정상 결제액</th><th>평균 달성률</th><th>총 서포터</th></tr></thead>
                            <tbody>
                                <% if (categoryStats == null) { %>
                                    <tr><td colspan="6" class="adm-performance-empty adm-analytics-error">카테고리 요약 조회 실패. 다시 조회해 주세요.</td></tr>
                                <% } else if (categoryStats.isEmpty()) { %>
                                    <tr><td colspan="6" class="adm-performance-empty">집계할 카테고리가 없습니다.</td></tr>
                                <% } else { for (String[] c : categoryStats) { %>
                                    <tr>
                                        <td><strong><%= esc(c[0]) %></strong></td>
                                        <td><%= c[1] %>건</td>
                                        <td style="font-weight:800; color:#00a2a2;"><%= nf.format(parseLongSafe(c[2])) %>원</td>
                                        <td><%= nf.format(parseLongSafe(c[5])) %>원</td>
                                        <td><%= c[3] %>%</td>
                                        <td><%= nf.format(parseIntSafe(c[4])) %>명</td>
                                    </tr>
                                <% }} %>
                            </tbody>
                        </table>
                    </div>
                </details>
            </div>

            <!-- 기간별 실적 -->
            <div class="adm-sub-panel" id="sub-dash-2">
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
                        <button type="button" class="adm-btn adm-btn-sm adm-btn-outline" onclick="switchSub('dashboard','dash-3')">프로젝트별 성과 보기</button>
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

                <div class="adm-chart-grid">
                    <article class="adm-card adm-chart-card" data-admin-chart="trend">
                        <div class="adm-card-head">
                            <h3 class="adm-card-title">펀딩 신청 · 결제 추이</h3>
                            <div class="adm-chart-actions"><span class="adm-pill pill-info"><%= periodRange.getLabel() %></span><button type="button" class="adm-btn adm-btn-sm adm-btn-outline" data-chart-expand="trend" disabled><i class="fa-solid fa-expand"></i> 확대</button></div>
                        </div>
                        <p class="adm-chart-note">유효 신청액(신청일)과 정상 결제액(완료일, 기존 주문은 신청일 대체)을 비교합니다.</p>
                        <p class="adm-chart-message" data-chart-message role="status">차트를 불러오는 중입니다.</p>
                        <div class="adm-chart-viewport" data-chart-viewport hidden><div class="adm-chart-canvas" data-chart-canvas><canvas role="img" aria-label="날짜별 유효 펀딩 신청액과 정상 결제액"></canvas></div></div>
                    </article>
                    <article class="adm-card adm-chart-card" data-admin-chart="categories">
                        <div class="adm-card-head">
                            <h3 class="adm-card-title">카테고리별 결제 성과</h3>
                            <div class="adm-chart-actions"><span class="adm-pill pill-info"><%= periodRange.getLabel() %></span><button type="button" class="adm-btn adm-btn-sm adm-btn-outline" data-chart-expand="categories" disabled><i class="fa-solid fa-expand"></i> 확대</button></div>
                        </div>
                        <p class="adm-chart-note">선택 기간의 정상 결제액 기준 내림차순 · 현재 프로젝트 카테고리로 집계합니다.</p>
                        <p class="adm-chart-message" data-chart-message role="status">차트를 불러오는 중입니다.</p>
                        <div class="adm-chart-viewport" data-chart-viewport hidden><div class="adm-chart-canvas" data-chart-canvas><canvas role="img" aria-label="카테고리별 정상 결제액"></canvas></div></div>
                    </article>
                </div>

                <% if (periodStats != null) { %>
                <details class="adm-card adm-analytics-details adm-period-daily">
                        <summary><span class="adm-card-title">일별 집계 데이터</span><span class="adm-kpi-sub">선택 기간 · 자세히 보기</span></summary>
                        <div class="adm-table-wrap">
                            <table class="adm-table">
                                <thead><tr><th>날짜</th><th>신청 건수</th><th>유효 신청액</th><th>결제 건수</th><th>정상 결제액</th><th>조회수</th><th>신규 회원</th></tr></thead>
                                <tbody>
                                <% if (periodStats.getDaily().isEmpty()) { %>
                                    <tr><td colspan="7">집계된 날짜가 없습니다.</td></tr>
                                <% } else { for (AdminPeriodDTO.Daily row : periodStats.getDaily()) { %>
                                    <tr><td><%= esc(row.getDate()) %></td><td><%= nf.format(row.getApplicationOrders()) %>건</td><td><%= nf.format(row.getApplicationAmount()) %>원</td><td><%= nf.format(row.getPaymentOrders()) %>건</td><td><%= nf.format(row.getPaymentAmount()) %>원</td><td><%= nf.format(row.getViews()) %>회</td><td><%= nf.format(row.getNewMembers()) %>명</td></tr>
                                <% }} %>
                                </tbody>
                            </table>
                        </div>
                </details>
                <% } %>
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
                                        <td><a href="Detail.wa?id=<%= row.getId() %>" style="font-weight:700; color:#191f28; text-decoration:none;"><%= esc(row.getTitle().isEmpty() ? "제목 없음" : row.getTitle()) %></a></td>
                                        <td><%= esc(row.getCategory()) %></td>
                                        <td><%= nf.format(row.getViews()) %>회</td>
                                        <td><%= nf.format(row.getApplications()) %>건</td>
                                        <td><span class="adm-pill pill-info"><%= row.getApplicationRate() == null ? "—" : String.format(Locale.KOREA, "%.1f%%", row.getApplicationRate()) %></span></td>
                                        <td><%= nf.format(row.getPaymentOrders()) %>건</td>
                                        <td style="font-weight:800;"><%= nf.format(row.getPaymentAmount()) %>원</td>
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
                <button type="button" class="adm-sub-btn" id="subbtn-sys-1" onclick="switchSub('system','sys-1')">상품 조회 로그</button>
                <button type="button" class="adm-sub-btn" id="subbtn-sys-2" onclick="switchSub('system','sys-2')">데이터 백업 (CSV)</button>
                <button type="button" class="adm-sub-btn" id="subbtn-sys-3" onclick="switchSub('system','sys-3')">작업 감사 로그 (원복)</button>
                <button type="button" class="adm-sub-btn" id="subbtn-sys-4" onclick="switchSub('system','sys-4')">서버 진단 · AI 상태</button>
            </div>

            <!-- 상품 조회 로그 -->
            <div class="adm-sub-panel" id="sub-sys-1">
                <div class="adm-card">
                    <div class="adm-toolbar">
                        <h3 class="adm-card-title">실시간 상세페이지 조회 로그 (<%= viewLogs.size() %>건)</h3>
                        <input type="text" class="adm-search" placeholder="🔍 사용자, 프로젝트 검색..." oninput="filterTable('tbl-sys-1', this.value)">
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table" id="tbl-sys-1">
                            <thead><tr><th>로그ID</th><th>조회시각</th><th>방문자</th><th>카테고리</th><th>조회한 프로젝트</th><th>메이커</th></tr></thead>
                            <tbody>
                                <% for (String[] v : viewLogs) { %>
                                    <tr>
                                        <td>#<%= v[0] %></td>
                                        <td style="font-size:12px; color:#6b7684;"><%= esc(v[7]) %></td>
                                        <td><strong><%= esc(v[2]) %></strong> (<%= esc(v[1]) %>)</td>
                                        <td><%= esc(v[5]) %></td>
                                        <td><a href="Detail.wa?id=<%= v[3] %>" style="font-weight:700; color:#191f28; text-decoration:none;"><%= esc(v[4]) %></a></td>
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
                    <div style="display:flex; gap:10px; flex-wrap:wrap;">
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
                                    <tr><td colspan="7" style="text-align:center; padding:24px; color:#868e96;">기록된 감사 로그가 없습니다.</td></tr>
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
                                        <td style="font-size:12px; color:#6b7684; white-space:nowrap;"><%= esc(lg[6]) %></td>
                                        <td style="white-space:nowrap;">
                                            <% if (canUndo) { %>
                                                <form action="AdminStatusAction.wa" method="post" style="display:inline;" onsubmit="return confirm('프로젝트 #<%= esc(lg[4]) %>의 처리를 취소하고 [<%= undoTargetStatus %>] 상태로 되돌릴까요?');">
                                                    <input type="hidden" name="cmd" value="UNDO_AI_PROJECT">
                                                    <input type="hidden" name="tab" value="system">
                                                    <input type="hidden" name="sub" value="sys-3">
                                                    <input type="hidden" name="productId" value="<%= esc(lg[4]) %>">
                                                    <input type="hidden" name="undoStatus" value="<%= undoTargetStatus %>">
                                                    <button type="submit" class="adm-btn adm-btn-sm adm-btn-outline">↩ 원복</button>
                                                </form>
                                            <% } else { %>
                                                <span style="font-size:11.5px; color:#adb5bd;">-</span>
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
                        <div style="font-size:16px; font-weight:900;">
                            <%= isDbHealthy ? "초록불 (정상): 서버와 데이터베이스가 쾌적하게 작동 중입니다." : "빨간불 (점검 필요): 데이터베이스 연결 상태를 확인해 주세요." %>
                        </div>
                        <div style="font-size:13px; margin-top:4px;">DB 응답 상태: <%= esc(serverDiag.get("dbStatus")) %> · 메모리: <%= esc(serverDiag.get("memoryUsed")) %></div>
                    </div>
                </div>

                <div class="adm-grid-2">
                    <div class="adm-card">
                        <div class="adm-card-head"><h3 class="adm-card-title">서버 환경 상세 진단</h3></div>
                        <table class="adm-table">
                            <tbody>
                                <% for (Map.Entry<String, String> d : serverDiag.entrySet()) { %>
                                    <tr><th style="width:150px;"><%= esc(d.getKey()) %></th><td><%= esc(d.getValue()) %></td></tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>

                    <div class="adm-card">
                        <div class="adm-card-head"><h3 class="adm-card-title">🤖 로컬 LLM (Ollama EXAONE 3.5) 가동 상태</h3></div>
                        <p style="font-size:13px; color:#6b7684; line-height:1.6; margin-top:0;">
                            외부 유료 API 키 없이 <strong>로컬 Ollama 서버(exaone3.5:2.4b)</strong>와 <strong>1시간 주기 무인 스케줄러</strong>가 자동 연동되어 무료로 작동 중입니다.<br>
                            Ollama가 일시 중지되더라도 기본 규칙 엔진으로 자동 전환되어 무중단 운영됩니다.
                        </p>
                        <form action="AdminStatusAction.wa" method="post" style="display:flex; gap:8px;">
                            <input type="hidden" name="cmd" value="SAVE_API_KEY">
                            <input type="hidden" name="tab" value="system">
                            <input type="hidden" name="sub" value="sys-4">
                            <input type="password" name="apiKey" class="adm-input" value="<%= esc(savedApiKey) %>" placeholder="예비 API Key (미입력 시 로컬 LLM 전용)">
                            <button type="submit" class="adm-btn adm-btn-blue">저장</button>
                        </form>
                    </div>
                </div>
                <% String savedAlertEmail = autoConfigs.containsKey("ALERT_EMAIL") ? autoConfigs.get("ALERT_EMAIL")[0] : ""; %>
                <div class="adm-card" style="margin-top:16px;">
                    <div class="adm-card-head">
                        <h3 class="adm-card-title">📧 관리자 이메일 자동 알림 (예외 건 발생 시 즉시 보고)</h3>
                        <span class="adm-pill <%= !savedAlertEmail.isEmpty() ? "pill-ok" : "pill-gray" %>">
                            <%= !savedAlertEmail.isEmpty() ? "연동됨" : "미설정" %>
                        </span>
                    </div>
                    <p style="font-size:13px; color:#6b7684; line-height:1.6; margin-top:0;">
                        알림을 받을 이메일 주소를 등록해 두면, <strong>환불 동반 취소 · 이상 거래(FDS) · 저평점 리뷰</strong>가 발생할 때만 자동으로 메일을 보냅니다.
                    </p>
                    <div style="display:flex; gap:8px; flex-wrap:wrap; align-items:center;">
                        <form action="AdminStatusAction.wa" method="post" style="display:flex; gap:8px; flex:1; min-width:280px;">
                            <input type="hidden" name="cmd" value="SAVE_ALERT_EMAIL">
                            <input type="hidden" name="tab" value="system">
                            <input type="hidden" name="sub" value="sys-4">
                            <input type="email" name="alertEmail" class="adm-input" value="<%= esc(savedAlertEmail) %>" placeholder="admin@example.com" style="flex:1;" required>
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
        <h3 style="margin:0 0 8px;">프로젝트 반려 및 보완 사유 작성</h3>
        <p id="rejectModalTitle" style="font-size:13px; color:#6b7684; margin:0 0 12px;"></p>
        <form action="AdminStatusAction.wa" method="post">
            <input type="hidden" name="cmd" id="rejectCmd" value="PROJECT_STATUS">
            <input type="hidden" name="action" value="REJECTED">
            <input type="hidden" name="tab" value="projects">
            <input type="hidden" name="sub" id="rejectModalSub" value="proj-1">
            <input type="hidden" name="filter" value="<%= esc(filter) %>">
            <input type="hidden" name="productId" id="rejectProductId">
            <textarea name="rejectReason" id="rejectReasonInput" class="adm-textarea" placeholder="메이커에게 전달할 보완·반려 사유를 입력하세요." required></textarea>
            <div style="display:flex; justify-content:flex-end; gap:8px; margin-top:14px;">
                <button type="button" class="adm-btn adm-btn-outline" onclick="closeModal('rejectModal')">취소</button>
                <button type="submit" class="adm-btn adm-btn-amber">반려 확정</button>
            </div>
        </form>
    </div>
</div>

<!-- 요청사항 상세 폼 확인 및 승인/반려 모달 -->
<div class="adm-modal-backdrop" id="reviewFormModal">
    <div class="adm-modal" style="max-width:560px; width:94%;">
        <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:12px;">
            <div style="display:flex; align-items:center; gap:8px;">
                <span id="rfReqBadge" class="adm-pill pill-info">등록요청</span>
                <span id="rfStateBadge" class="adm-pill pill-warn">승인 대기</span>
                <strong id="rfPidText" style="font-size:15px; color:#191f28;"></strong>
            </div>
            <button type="button" onclick="closeModal('reviewFormModal')" style="background:none; border:none; font-size:20px; color:#868e96; cursor:pointer;">✕</button>
        </div>

        <table class="adm-table" style="margin-bottom:14px; font-size:13px;">
            <tbody>
                <tr><th style="width:110px;">프로젝트명</th><td id="rfTitle" style="font-weight:800;"></td></tr>
                <tr><th>메이커 / 분류</th><td id="rfMakerCat"></td></tr>
                <tr><th>목표 / 모금액</th><td id="rfMoney"></td></tr>
                <tr><th>등록 스토리</th><td id="rfCore" style="white-space:pre-line; line-height:1.5; color:#333d4b;"></td></tr>
                <tr><th id="rfReasonLabel">요청 사유</th><td id="rfReason" style="white-space:pre-line; line-height:1.5; color:#c92a2a; font-weight:700;"></td></tr>
            </tbody>
        </table>

        <form id="reviewDecisionForm" action="AdminStatusAction.wa" method="post">
            <input type="hidden" name="cmd" id="rfCmd" value="">
            <input type="hidden" name="action" id="rfAction" value="">
            <input type="hidden" name="tab" value="projects">
            <input type="hidden" name="sub" value="proj-1">
            <input type="hidden" name="filter" value="<%= esc(filter) %>">
            <input type="hidden" name="productId" id="rfProductId" value="">

            <div style="margin-bottom:14px;">
                <label style="display:block; font-size:12.5px; font-weight:800; color:#495057; margin-bottom:6px;">
                    반려 시 전달할 사유 (반려 버튼 클릭 시 전송)
                </label>
                <textarea name="rejectReason" id="rfRejectReason" class="adm-textarea" style="min-height:70px;"
                          placeholder="반려 사유를 입력하세요."></textarea>
            </div>

            <div style="display:flex; justify-content:space-between; align-items:center; gap:8px;">
                <button type="button" class="adm-btn adm-btn-outline" onclick="closeModal('reviewFormModal')">닫기</button>
                <div style="display:flex; gap:8px;">
                    <button type="button" id="rfApproveBtn" class="adm-btn adm-btn-green" onclick="submitReviewDecision('APPROVE')">등록승인</button>
                    <button type="button" id="rfRejectBtn" class="adm-btn adm-btn-amber" onclick="submitReviewDecision('REJECT')">등록반려</button>
                </div>
            </div>
        </form>
    </div>
</div>

<!-- 메이커 정산 명세서 모달 -->
<div class="adm-modal-backdrop" id="statementModal">
    <div class="adm-modal">
        <h3 style="margin:0 0 12px;">📄 S-M-L 메이커 정산 명세서</h3>
        <table class="adm-table" style="margin-bottom:16px;">
            <tbody>
                <tr><th>프로젝트</th><td id="stTitle"></td></tr>
                <tr><th>메이커</th><td id="stMaker"></td></tr>
                <tr><th id="stTotalLabel">결제 완료 금액</th><td id="stTotal"></td></tr>
                <tr><th>플랫폼 수수료 (20%)</th><td id="stFee" style="color:#c92a2a;"></td></tr>
                <tr><th>메이커 정산액 (80%)</th><td id="stPayout" style="font-weight:900; color:#0ca678; font-size:16px;"></td></tr>
                <tr><th>정산 상태 / 일시</th><td id="stMeta"></td></tr>
            </tbody>
        </table>
        <div style="display:flex; justify-content:flex-end; gap:8px;">
            <button type="button" class="adm-btn adm-btn-blue" onclick="window.print()"><i class="fa-solid fa-print"></i> 인쇄 / PDF</button>
            <button type="button" class="adm-btn adm-btn-outline" onclick="closeModal('statementModal')">닫기</button>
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

<%@ include file="wadiz_footer.jsp" %>

<script type="application/json" id="adminChartData"><%= adminChartDataJson %></script>
<script src="wadiz_admin_charts.js?v=4"></script>
<script src="wadiz_admin_purchase.js?v=2"></script>
<script src="wadiz_admin_settlement.js?v=2"></script>
<script>
const INITIAL_TAB = '<%= esc(activeTab) %>';
const INITIAL_SUB = '<%= esc(activeSub) %>';

const DEFAULT_SUB = {
    projects: 'proj-1',
    finance: 'fin-1',
    crm: 'crm-1',
    cs: 'cs-1',
    dashboard: 'dash-1',
    system: 'sys-1'
};

window.addEventListener('DOMContentLoaded', () => {
    let tab = INITIAL_TAB;
    if (tab === 'settlement' || tab === 'orders') tab = 'finance';
    if (!DEFAULT_SUB[tab]) tab = 'dashboard';
    const oldPerformanceLink = tab === 'dashboard' && INITIAL_SUB === 'dash-2'
        && window.location.hash === '#project-performance';
    const sub = oldPerformanceLink ? 'dash-3' : INITIAL_SUB || DEFAULT_SUB[tab];
    switchTab(tab, sub);

    const supporterSearch = document.getElementById('supporter-search');
    const withdrawnSearchLink = document.getElementById('withdrawn-search-link');
    if (supporterSearch && withdrawnSearchLink) {
        const updateWithdrawnLink = () => {
            const url = new URL(withdrawnSearchLink.href);
            const keyword = supporterSearch.value.trim();
            if (keyword) url.searchParams.set('withdrawnKeyword', keyword);
            else url.searchParams.delete('withdrawnKeyword');
            withdrawnSearchLink.href = url.toString();
        };
        supporterSearch.addEventListener('input', updateWithdrawnLink);
        updateWithdrawnLink();
    }
});

function switchTab(tab, sub) {
    document.querySelectorAll('.adm-nav-btn').forEach(el => el.classList.remove('active'));
    document.querySelectorAll('.adm-section').forEach(el => el.classList.remove('active'));

    const nav = document.getElementById('nav-' + tab);
    const sec = document.getElementById('sec-' + tab);
    if (nav) nav.classList.add('active');
    if (sec) sec.classList.add('active');

    updateContextAiBar(tab);
    switchSub(tab, sub || DEFAULT_SUB[tab]);
}

function updateContextAiBar(tab) {
    const bar = document.getElementById('admContextAiBar');
    if (!bar) return;

    const labels = {
        projects: '프로젝트 심사 · AI 퀵 액션',
        finance: '재무 · 결제 · AI 일괄 처리',
        cs: '게시판 · CS · AI 자동 답변',
        dashboard: '종합 브리핑 · 빠른 내보내기'
    };

    let visibleCount = 0;
    bar.querySelectorAll('.adm-ctx-btn').forEach(btn => {
        const tabs = (btn.getAttribute('data-tabs') || '').split(',');
        if (tabs.includes(tab)) {
            btn.style.display = '';
            visibleCount++;
        } else {
            btn.style.display = 'none';
        }
    });

    const labelEl = document.getElementById('admContextAiLabel');
    if (labelEl && labels[tab]) labelEl.textContent = labels[tab];
    bar.style.display = visibleCount > 0 ? 'flex' : 'none';
}

function switchSub(tab, subId) {
    const sec = document.getElementById('sec-' + tab);
    if (!sec) return;
    if (tab === 'finance' && subId === 'fin-2') subId = 'fin-1';
    sec.querySelectorAll('.adm-sub-btn').forEach(el => {
        el.classList.remove('active');
        el.removeAttribute('aria-current');
    });
    sec.querySelectorAll('.adm-sub-panel').forEach(el => el.classList.remove('active'));

    const btn = document.getElementById('subbtn-' + subId);
    const panel = document.getElementById('sub-' + subId);
    if (btn) {
        btn.classList.add('active');
        btn.setAttribute('aria-current', 'page');
    }
    if (panel) panel.classList.add('active');

    const url = new URL(window.location.href);
    url.searchParams.set('tab', tab);
    url.searchParams.set('sub', subId);
    if (url.hash === '#project-performance') url.hash = '';
    if (subId !== 'crm-5') {
        url.searchParams.delete('withdrawnKeyword');
        url.searchParams.delete('withdrawnPage');
    }
    history.replaceState(null, '', url.toString());

    if (tab === 'dashboard' && panel && window.AdminDashboardCharts) window.AdminDashboardCharts.render(panel);
    if (subId === 'fin-3' && window.AdminPurchaseHistory) window.AdminPurchaseHistory.activate();
    if (subId === 'fin-1' && window.AdminSettlementList) window.AdminSettlementList.activate();
}

function filterTable(tableId, keyword) {
    const kw = (keyword || '').trim().toLowerCase();
    const tbl = document.getElementById(tableId);
    if (!tbl) return;
    tbl.querySelectorAll('tbody tr').forEach(tr => {
        tr.style.display = tr.textContent.toLowerCase().includes(kw) ? '' : 'none';
    });
}

function toggleAllProjCheck(master) {
    const checked = master.checked;
    document.querySelectorAll('#tbl-proj-1 tbody tr.proj-main-row').forEach(tr => {
        if (tr.style.display === 'none') return; // 필터로 숨겨진 행은 제외
        const chk = tr.querySelector('.proj-row-chk');
        if (chk) chk.checked = checked;
    });
    updateBulkSelectionCount();
}

function updateBulkSelectionCount() {
    const checkedList = document.querySelectorAll('#tbl-proj-1 tbody tr.proj-main-row .proj-row-chk:checked');
    const el = document.getElementById('projSelectedCount');
    if (el) el.textContent = '(선택 ' + checkedList.length + '건)';
}

async function runBulkReview(type) {
    const checkedBoxes = Array.from(document.querySelectorAll('#tbl-proj-1 tbody tr.proj-main-row .proj-row-chk:checked'))
        .filter(chk => chk.closest('tr').style.display !== 'none');

    if (checkedBoxes.length === 0) {
        alert('먼저 일괄 처리할 프로젝트를 체크박스로 선택해 주세요.');
        return;
    }

    let rejectReason = '';
    if (type === 'APPROVE') {
        if (!confirm('선택한 ' + checkedBoxes.length + '건의 프로젝트를 모두 승인 처리할까요?\n(수정/취소 요청 건은 기존 결제 자동 환불 및 알림이 함께 발송됩니다.)')) {
            return;
        }
    } else {
        const input = prompt('선택한 ' + checkedBoxes.length + '건에 적용할 공통 반려 사유를 입력해 주세요:', '운영 기준 검토 결과 보완이 필요하여 반려되었습니다.');
        if (input === null) return;
        rejectReason = input.trim();
        if (!rejectReason) {
            alert('반려 사유를 입력해 주세요.');
            return;
        }
    }

    for (const chk of checkedBoxes) {
        const pid = chk.value;
        const reqKey = chk.getAttribute('data-req') || 'NEW';
        const params = new URLSearchParams();
        params.append('tab', 'projects');
        params.append('sub', 'proj-1');
        params.append('filter', 'ALL');
        params.append('productId', pid);

        if (type === 'APPROVE') {
            if (reqKey === 'EDIT') {
                params.append('cmd', 'EDIT_APPROVE');
            } else if (reqKey === 'CANCEL') {
                params.append('cmd', 'CANCEL_APPROVE');
            } else {
                params.append('cmd', 'PROJECT_STATUS');
                params.append('action', 'APPROVED');
            }
        } else {
            params.append('rejectReason', rejectReason);
            if (reqKey === 'EDIT') {
                params.append('cmd', 'EDIT_REJECT');
            } else if (reqKey === 'CANCEL') {
                params.append('cmd', 'CANCEL_REJECT');
            } else {
                params.append('cmd', 'PROJECT_STATUS');
                params.append('action', 'REJECTED');
            }
        }

        await fetch('AdminStatusAction.wa', {
            method: 'POST',
            headers: { 'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8' },
            body: params.toString()
        });
    }

    alert('선택한 ' + checkedBoxes.length + '건의 일괄 ' + (type === 'APPROVE' ? '승인' : '반려') + ' 처리가 완료되었습니다.');
    location.reload();
}

function resetProjFilters() {
    document.getElementById('projSearchInput').value = '';
    document.getElementById('projDateFrom').value = '';
    document.getElementById('projDateTo').value = '';
    document.getElementById('projCategoryFilter').value = '';
    document.getElementById('projReqFilter').value = '';
    document.getElementById('projStateFilter').value = '';
    document.getElementById('projSortFilter').value = 'DATE_DESC';
    applyProjFilters();
}

function applyProjFilters() {
    const kw = (document.getElementById('projSearchInput')?.value || '').trim().toLowerCase();
    const dateFrom = (document.getElementById('projDateFrom')?.value || '').trim();
    const dateTo = (document.getElementById('projDateTo')?.value || '').trim();
    const cat = (document.getElementById('projCategoryFilter')?.value || '').trim();
    const req = (document.getElementById('projReqFilter')?.value || '').trim();
    const st = (document.getElementById('projStateFilter')?.value || '').trim();
    const sortBy = (document.getElementById('projSortFilter')?.value || 'DATE_DESC');

    const tbody = document.querySelector('#tbl-proj-1 tbody');
    if (!tbody) return;

    const mainRows = Array.from(tbody.querySelectorAll('tr.proj-main-row'));

    // 1) 정렬
    mainRows.sort((a, b) => {
        const idA = parseInt(a.getAttribute('data-pid') || '0', 10);
        const idB = parseInt(b.getAttribute('data-pid') || '0', 10);
        const dA = a.getAttribute('data-date') || '';
        const dB = b.getAttribute('data-date') || '';

        if (sortBy === 'DATE_ASC') return dA.localeCompare(dB) || (idA - idB);
        if (sortBy === 'ID_DESC') return idB - idA;
        if (sortBy === 'ID_ASC') return idA - idB;
        if (sortBy === 'WAIT_FIRST') {
            const wA = a.getAttribute('data-state') === '승인 대기' ? 0 : 1;
            const wB = b.getAttribute('data-state') === '승인 대기' ? 0 : 1;
            return (wA - wB) || dB.localeCompare(dA) || (idB - idA);
        }
        return dB.localeCompare(dA) || (idB - idA); // 기본값: DATE_DESC (날짜 최신순)
    });

    // 2) 필터링 및 이력 행 함께 재배치
    let visibleCnt = 0;
    mainRows.forEach(tr => {
        const pid = tr.getAttribute('data-pid');
        const rowDate = (tr.getAttribute('data-date') || '').slice(0, 10); // YYYY-MM-DD

        const matchKw = !kw || (tr.getAttribute('data-search') || '').includes(kw);
        const matchDate = (!dateFrom || (rowDate && rowDate >= dateFrom))
                       && (!dateTo || (rowDate && rowDate <= dateTo));
        const matchCat = !cat || (tr.getAttribute('data-category') || '') === cat;
        const matchReq = !req || (tr.getAttribute('data-req') || '') === req;
        const matchSt = !st || (tr.getAttribute('data-state') || '') === st;

        const show = matchKw && matchDate && matchCat && matchReq && matchSt;
        tr.style.display = show ? '' : 'none';
        if (show) visibleCnt++;

        tbody.appendChild(tr);
        tbody.querySelectorAll('tr.proj-hist-row-' + pid).forEach(hRow => {
            hRow.style.display = 'none';
            tbody.appendChild(hRow);
        });
    });

    const cntEl = document.getElementById('projResultCount');
    if (cntEl) cntEl.textContent = '프로젝트 ' + visibleCnt + '건';
}

function escapeHtml(str) {
    return String(str == null ? '' : str)
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;')
        .replace(/'/g, '&#39;');
}

function speakText(text) {
    const ttsChk = document.getElementById('ttsEnabledChk');
    if (!ttsChk || !ttsChk.checked) return;
    if (!('speechSynthesis' in window) || !text) return;

    window.speechSynthesis.cancel();
    const clean = String(text).replace(/[\*#`_~]/g, ' ').replace(/\s+/g, ' ').trim();
    const utter = new SpeechSynthesisUtterance(clean);
    utter.lang = 'ko-KR';
    utter.rate = 1.05;
    utter.pitch = 1.0;

    const voices = window.speechSynthesis.getVoices();
    const koVoice = voices.find(v => v.lang && v.lang.toLowerCase().includes('ko'));
    if (koVoice) utter.voice = koVoice;

    window.speechSynthesis.speak(utter);
}

function readDailyBriefing() {
    const items = document.querySelectorAll('#aiBriefingList li');
    if (!items.length) {
        speakText('현재 읽어드릴 운영 브리핑 내용이 없습니다.');
        return;
    }
    const lines = Array.from(items).map(li => li.textContent.trim());
    const fullText = '오늘의 운영 브리핑을 말씀드리겠습니다. ' + lines.join(' ');
    const box = document.getElementById('aiReplyBox');
    box.style.display = 'block';
    box.innerHTML = '<span class="adm-pill pill-purple" style="margin-right:6px;">📢 음성 브리핑 재생 중</span>' + escapeHtml(fullText);

    const ttsChk = document.getElementById('ttsEnabledChk');
    if (ttsChk) ttsChk.checked = true;
    speakText(fullText);
}

function executeAiCommand(cmd, isDanger, btnEl) {
    if (cmd.startsWith('EXPORT_CSV:')) {
        const target = cmd.split(':')[1] || 'orders';
        speakText('요청하신 엑셀 파일 다운로드를 시작합니다.');
        window.location.href = 'Admin.wa?mode=exportCsv&target=' + encodeURIComponent(target);
        return;
    }

    if (isDanger && !confirm('환불은 서포터 결제 상태가 즉시 변경되는 중요 작업입니다. 정말 실행할까요?')) {
        return;
    }

    const box = document.getElementById('aiReplyBox');
    if (box) {
        box.style.display = 'block';
        box.innerHTML = '<i class="fa-solid fa-spinner fa-spin"></i> AI 무인 관제 작업을 실행 중입니다...';
    }

    let origHtml = '';
    if (btnEl) {
        origHtml = btnEl.innerHTML;
        btnEl.disabled = true;
        btnEl.innerHTML = '<i class="fa-solid fa-spinner fa-spin"></i> 처리 중...';
    }

    fetch('Admin.wa?mode=aiExec&cmd=' + encodeURIComponent(cmd), { method: 'POST' })
        .then(res => res.json())
        .then(res => {
            const msg = res.message || '처리가 완료되었습니다.';
            if (box) {
                box.style.display = 'block';
                box.innerHTML =
                    '<div style="display:flex; justify-content:space-between; align-items:center; gap:12px; flex-wrap:wrap;">' +
                    '<div><span class="adm-pill pill-ok" style="margin-right:6px;">🤖 AI 실행 완료</span>' + escapeHtml(msg) + '</div>' +
                    '<button type="button" class="adm-btn adm-btn-sm adm-btn-blue" onclick="location.reload()">최신 현황 새로고침</button>' +
                    '</div>';
            }
            speakText(msg);

            if (res.ok && res.reload) {
                setTimeout(() => { location.reload(); }, 2200);
            } else if (btnEl) {
                btnEl.disabled = false;
                btnEl.innerHTML = origHtml;
            }
        })
        .catch(() => {
            alert('명령 실행 중 오류가 발생했습니다.');
            if (btnEl) {
                btnEl.disabled = false;
                btnEl.innerHTML = origHtml;
            }
        });
}

function requestAiCsDraft(btn) {
    const qid = btn.getAttribute('data-qid');
    const cat = btn.getAttribute('data-cat') || '';
    const title = btn.getAttribute('data-title') || '';
    const content = btn.getAttribute('data-content') || '';
    const area = document.getElementById('qna-ans-' + qid);

    btn.disabled = true;
    const orig = btn.innerHTML;
    btn.innerHTML = '<i class="fa-solid fa-spinner fa-spin"></i> 작성 중...';

    const params = new URLSearchParams({ mode: 'aiCsDraft', category: cat, title: title, content: content });
    fetch('Admin.wa?' + params.toString())
        .then(res => res.json())
        .then(data => {
            if (area && data.draft) area.value = data.draft;
        })
        .finally(() => {
            btn.disabled = false;
            btn.innerHTML = orig;
        });
}

function openRejectModal(btn) {
    document.getElementById('rejectCmd').value = btn.getAttribute('data-cmd') || 'PROJECT_STATUS';
    document.getElementById('rejectProductId').value = btn.getAttribute('data-pid');
    document.getElementById('rejectModalSub').value = btn.getAttribute('data-sub') || 'proj-1';
    document.getElementById('rejectModalTitle').textContent = '대상 프로젝트: ' + btn.getAttribute('data-title');
    const draft = btn.getAttribute('data-draft') || '프로젝트 세부 소개 및 리워드 구성 보완 후 재심사를 요청드립니다.';
    document.getElementById('rejectReasonInput').value = draft;
    document.getElementById('rejectModal').classList.add('open');
}

let currentReviewReqKey = 'NEW';

function openReviewFormModal(btn) {
    currentReviewReqKey = btn.getAttribute('data-reqkey') || 'NEW';
    const pid = btn.getAttribute('data-pid');
    const reqLabel = btn.getAttribute('data-reqlabel') || '등록요청';
    const stateLabel = btn.getAttribute('data-statelabel') || '';

    document.getElementById('rfProductId').value = pid;
    document.getElementById('rfPidText').textContent = '프로젝트 #' + pid;
    document.getElementById('rfReqBadge').textContent = reqLabel;
    document.getElementById('rfStateBadge').textContent = stateLabel;

    document.getElementById('rfTitle').textContent = btn.getAttribute('data-title') || '-';
    document.getElementById('rfMakerCat').textContent = (btn.getAttribute('data-maker') || '-') + ' · ' + (btn.getAttribute('data-category') || '-');
    document.getElementById('rfMoney').textContent = '목표 ' + (btn.getAttribute('data-target') || '-') + ' / 현재 ' + (btn.getAttribute('data-total') || '-') + ' (' + (btn.getAttribute('data-remday') || '-') + ')';
    document.getElementById('rfCore').textContent = btn.getAttribute('data-core') || '-';
    document.getElementById('rfReason').textContent = btn.getAttribute('data-reason') || '-';

    const draft = btn.getAttribute('data-draft') || '';
    const appBtn = document.getElementById('rfApproveBtn');
    const rejBtn = document.getElementById('rfRejectBtn');
    const reasonLabel = document.getElementById('rfReasonLabel');

    appBtn.style.background = '';
    appBtn.style.color = '';
    appBtn.className = 'adm-btn';

    if (currentReviewReqKey === 'EDIT') {
        reasonLabel.textContent = '수정 요청 사유';
        appBtn.textContent = '수정승인';
        appBtn.style.background = '#74c0fc';
        appBtn.style.color = '#fff';
        rejBtn.textContent = '수정반려';
        document.getElementById('rfRejectReason').value = draft || '수정 요청 내용 보완 후 재신청해 주세요.';
    } else if (currentReviewReqKey === 'CANCEL') {
        reasonLabel.textContent = '취소 신청 사유';
        appBtn.textContent = '취소승인';
        appBtn.classList.add('adm-btn-red');
        rejBtn.textContent = '취소반려';
        document.getElementById('rfRejectReason').value = '진행 중인 서포터 보호를 위해 취소 신청이 반려되었습니다.';
    } else {
        reasonLabel.textContent = '심사 메모/이력';
        appBtn.textContent = '등록승인';
        appBtn.classList.add('adm-btn-green');
        rejBtn.textContent = '등록반려';
        document.getElementById('rfRejectReason').value = draft || '프로젝트 세부 소개 및 리워드 구성 보완 후 재심사를 요청드립니다.';
    }

    document.getElementById('reviewFormModal').classList.add('open');
}

function submitReviewDecision(type) {
    const form = document.getElementById('reviewDecisionForm');
    const cmdEl = document.getElementById('rfCmd');
    const actEl = document.getElementById('rfAction');
    const reasonEl = document.getElementById('rfRejectReason');

    if (type === 'APPROVE') {
        if (currentReviewReqKey === 'EDIT') {
            if (!confirm('수정 권한을 승인할까요?\n기존 결제/예약 건은 자동 환불되며 구매자와 판매자에게 알림이 발송됩니다.')) return;
            cmdEl.value = 'EDIT_APPROVE';
            actEl.value = '';
        } else if (currentReviewReqKey === 'CANCEL') {
            if (!confirm('취소 신청을 승인할까요?\n기존 결제/예약 건이 전액 자동 환불되며 구매자와 판매자에게 알림이 발송됩니다.')) return;
            cmdEl.value = 'CANCEL_APPROVE';
            actEl.value = '';
        } else {
            cmdEl.value = 'PROJECT_STATUS';
            actEl.value = 'APPROVED';
        }
    } else {
        if (!reasonEl.value.trim()) {
            alert('반려 사유를 입력해 주세요.');
            reasonEl.focus();
            return;
        }
        if (currentReviewReqKey === 'EDIT') {
            cmdEl.value = 'EDIT_REJECT';
            actEl.value = '';
        } else if (currentReviewReqKey === 'CANCEL') {
            cmdEl.value = 'CANCEL_REJECT';
            actEl.value = '';
        } else {
            cmdEl.value = 'PROJECT_STATUS';
            actEl.value = 'REJECTED';
        }
    }
    form.submit();
}

function toggleProjHistory(pid, btn) {
    const rows = document.querySelectorAll('.proj-hist-row-' + pid);
    if (!rows.length) return;
    const isHidden = (rows[0].style.display === 'none');
    rows.forEach(tr => {
        tr.style.display = isHidden ? '' : 'none';
    });
    if (btn) {
        btn.textContent = btn.textContent.replace(isHidden ? '▾' : '▴', isHidden ? '▴' : '▾');
    }
}

function openStatementModal(btn) {
    document.getElementById('stTotalLabel').textContent = btn.dataset.fallback === 'true' ? '기존 모금액 (참고)' : '결제 완료 금액';
    document.getElementById('stTitle').textContent = '[#' + btn.getAttribute('data-id') + '] ' + btn.getAttribute('data-title');
    document.getElementById('stMaker').textContent = btn.getAttribute('data-maker');
    document.getElementById('stTotal').textContent = btn.getAttribute('data-total') + '원';
    document.getElementById('stFee').textContent = '- ' + btn.getAttribute('data-fee') + '원';
    document.getElementById('stPayout').textContent = btn.getAttribute('data-payout') + '원';
    document.getElementById('stMeta').textContent = btn.getAttribute('data-status') + ' (' + btn.getAttribute('data-date') + ')';
    document.getElementById('statementModal').classList.add('open');
}

function closeModal(id) {
    document.getElementById(id).classList.remove('open');
}
</script>
</body>
</html>
