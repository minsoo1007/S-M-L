<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.text.NumberFormat, wadiz.product.dto.ProductDTO, wadiz.admin.dto.AdminStatDTO" %>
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
    private String stepLabel(String step) {
        if ("STEP2".equals(step)) return "2단계: 리워드 제작 중";
        if ("STEP3".equals(step)) return "3단계: 검수 · 포장";
        if ("STEP4".equals(step)) return "4단계: 배송 완료";
        return "1단계: 결제 확정";
    }
    private String statusKo(String st) {
        if ("PENDING".equalsIgnoreCase(st)) return "심사 대기";
        if ("EDIT_REQ".equalsIgnoreCase(st)) return "✏️ 수정 신청";
        if ("EDIT_ALLOWED".equalsIgnoreCase(st)) return "🔓 수정 권한 부여됨";
        if ("CANCEL_REQ".equalsIgnoreCase(st)) return "🚫 취소 신청";
        if ("CANCELED".equalsIgnoreCase(st)) return "🚫 취소 완료";
        if ("REJECTED".equalsIgnoreCase(st)) return "보완 반려";
        return "승인 완료";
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

    Map<Integer, String> createdDates = (Map<Integer, String>) request.getAttribute("createdDates");
    if (createdDates == null) createdDates = new HashMap<Integer, String>();

    Map<Integer, String[]> projectMetaMap = (Map<Integer, String[]>) request.getAttribute("projectMetaMap");
    if (projectMetaMap == null) projectMetaMap = new HashMap<Integer, String[]>();

    Map<Integer, String[]> aiProjectScores = (Map<Integer, String[]>) request.getAttribute("aiProjectScores");
    if (aiProjectScores == null) aiProjectScores = new HashMap<Integer, String[]>();

    List<String[]> dailyTrend = (List<String[]>) request.getAttribute("dailyTrend");
    if (dailyTrend == null) dailyTrend = new ArrayList<String[]>();

    List<String[]> categoryStats = (List<String[]>) request.getAttribute("categoryStats");
    if (categoryStats == null) categoryStats = new ArrayList<String[]>();

    List<String[]> payMethodStats = (List<String[]>) request.getAttribute("payMethodStats");
    if (payMethodStats == null) payMethodStats = new ArrayList<String[]>();

    List<String[]> conversionReport = (List<String[]>) request.getAttribute("conversionReport");
    if (conversionReport == null) conversionReport = new ArrayList<String[]>();

    List<String[]> settlementList = (List<String[]>) request.getAttribute("settlementList");
    if (settlementList == null) settlementList = new ArrayList<String[]>();

    List<String[]> orderLogs = (List<String[]>) request.getAttribute("orderLogs");
    if (orderLogs == null) orderLogs = new ArrayList<String[]>();

    List<String[]> anomalyOrders = (List<String[]>) request.getAttribute("anomalyOrders");
    if (anomalyOrders == null) anomalyOrders = new ArrayList<String[]>();

    List<String[]> memberList = (List<String[]>) request.getAttribute("memberList");
    if (memberList == null) memberList = new ArrayList<String[]>();

    List<String[]> makerList = (List<String[]>) request.getAttribute("makerList");
    if (makerList == null) makerList = new ArrayList<String[]>();

    List<String[]> qnaLogs = (List<String[]>) request.getAttribute("qnaLogs");
    if (qnaLogs == null) qnaLogs = new ArrayList<String[]>();

    List<String[]> commentLogs = (List<String[]>) request.getAttribute("commentLogs");
    if (commentLogs == null) commentLogs = new ArrayList<String[]>();

    List<String[]> noticeList = (List<String[]>) request.getAttribute("noticeList");
    if (noticeList == null) noticeList = new ArrayList<String[]>();

    List<String[]> disputeList = (List<String[]>) request.getAttribute("disputeList");
    if (disputeList == null) disputeList = new ArrayList<String[]>();

    List<String[]> bannerList = (List<String[]>) request.getAttribute("bannerList");
    if (bannerList == null) bannerList = new ArrayList<String[]>();

    List<ProductDTO> topRankingList = (List<ProductDTO>) request.getAttribute("topRankingList");
    if (topRankingList == null) topRankingList = new ArrayList<ProductDTO>();

    List<String[]> pushHistory = (List<String[]>) request.getAttribute("pushHistory");
    if (pushHistory == null) pushHistory = new ArrayList<String[]>();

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

    String lifecycleJson = (String) request.getAttribute("lifecycleJson");
    if (lifecycleJson == null) lifecycleJson = "{}";
    String dailyTrendJson = (String) request.getAttribute("dailyTrendJson");
    if (dailyTrendJson == null) dailyTrendJson = "[]";
    String categoryStatsJson = (String) request.getAttribute("categoryStatsJson");
    if (categoryStatsJson == null) categoryStatsJson = "[]";
    String payMethodJson = (String) request.getAttribute("payMethodJson");
    if (payMethodJson == null) payMethodJson = "[]";

    NumberFormat nf = NumberFormat.getInstance();

    // AI 안전 승인 후보 건수 계산
    int aiSafePendingCount = 0;
    for (ProductDTO p : allProjects) {
        if ("PENDING".equalsIgnoreCase(p.getStatus())) {
            String[] sc = aiProjectScores.get(p.getId());
            if (sc != null && parseIntSafe(sc[0]) >= 85) aiSafePendingCount++;
        }
    }

    int totalReviewTodo = stat.getPendingProjects() + stat.getChangeReqProjects();

    // Gemini API 키 연결 여부
    String savedApiKey = autoConfigs.containsKey("GEMINI_API_KEY") ? autoConfigs.get("GEMINI_API_KEY")[0] : "";
    boolean hasGeminiKey = savedApiKey != null && !savedApiKey.trim().isEmpty();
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
    <link rel="stylesheet" href="css/admin_autopilot.css?v=2">
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
</head>
<body class="adm-body">

<!-- 상단 통합 네비게이션 -->
<header class="adm-topbar">
    <div class="adm-brand">
        <i class="fa-solid fa-robot" style="color:#00c4c4;"></i>
        <span>S-M-L AI 운영 관제 센터</span>
        <span class="adm-brand-pill">8대 분류 · 32개 기능 · 오토파일럿</span>
    </div>
    <div class="adm-top-actions">
        <%@ include file="wadiz_notify.jsp" %>
        <a href="Support.wa" class="adm-top-link">🎧 고객센터</a>
        <a href="Maker.wa" class="adm-top-link">🛠️ 메이커 스튜디오</a>
        <a href="Main.wa" class="adm-top-link mint">← 메인 스토어</a>
    </div>
</header>

<div class="adm-shell">

    <!-- 좌측 8대 분류 사이드바 -->
    <aside class="adm-sidebar">
        <div class="adm-side-caption">8대 통합 운영 메뉴</div>

        <button type="button" class="adm-nav-btn" id="nav-dashboard" onclick="switchTab('dashboard', 'dash-1')">
            <span class="adm-nav-left"><i class="fa-solid fa-gauge-high"></i>1. 대시보드 및 통계</span>
            <span class="adm-nav-badge">4</span>
        </button>

        <button type="button" class="adm-nav-btn" id="nav-projects" onclick="switchTab('projects', '<%= (stat.getChangeReqProjects() > 0 && stat.getPendingProjects() == 0) ? "proj-5" : "proj-1" %>')">
            <span class="adm-nav-left"><i class="fa-solid fa-clipboard-check"></i>2. 프로젝트 심사</span>
            <span class="adm-nav-badge <%= totalReviewTodo > 0 ? "warn" : "" %>"><%= totalReviewTodo %></span>
        </button>

        <button type="button" class="adm-nav-btn" id="nav-settlement" onclick="switchTab('settlement', 'settle-1')">
            <span class="adm-nav-left"><i class="fa-solid fa-won-sign"></i>3. 정산 관리</span>
            <span class="adm-nav-badge">20/80</span>
        </button>

        <button type="button" class="adm-nav-btn" id="nav-orders" onclick="switchTab('orders', 'ord-1')">
            <span class="adm-nav-left"><i class="fa-solid fa-credit-card"></i>4. 주문 및 결제 관제</span>
            <span class="adm-nav-badge <%= !anomalyOrders.isEmpty() ? "danger" : "" %>"><%= orderLogs.size() %></span>
        </button>

        <button type="button" class="adm-nav-btn" id="nav-crm" onclick="switchTab('crm', 'crm-1')">
            <span class="adm-nav-left"><i class="fa-solid fa-users"></i>5. 회원 및 메이커 CRM</span>
            <span class="adm-nav-badge"><%= stat.getTotalMembers() %></span>
        </button>

        <button type="button" class="adm-nav-btn" id="nav-cs" onclick="switchTab('cs', 'cs-1')">
            <span class="adm-nav-left"><i class="fa-solid fa-headset"></i>6. CS 커뮤니티</span>
            <span class="adm-nav-badge <%= stat.getWaitingQnaCount() > 0 ? "warn" : "" %>"><%= stat.getWaitingQnaCount() %></span>
        </button>

        <button type="button" class="adm-nav-btn" id="nav-store" onclick="switchTab('store', 'store-1')">
            <span class="adm-nav-left"><i class="fa-solid fa-store"></i>7. 스토어 전시</span>
            <span class="adm-nav-badge"><%= bannerList.size() %></span>
        </button>

        <button type="button" class="adm-nav-btn" id="nav-system" onclick="switchTab('system', 'sys-1')">
            <span class="adm-nav-left"><i class="fa-solid fa-server"></i>8. 시스템 로그</span>
            <span class="adm-nav-badge"><%= isDbHealthy ? "정상" : "점검" %></span>
        </button>

        <!-- 사이드바 하단: 원클릭 오토파일럿 박스 -->
        <div class="adm-side-autopilot">
            <h4><i class="fa-solid fa-wand-magic-sparkles" style="color:#00c4c4;"></i> 원클릭 AI 오토파일럿</h4>
            <p>켜져 있는 자동화 규칙(안전 승인·수정 승인·마감 정산·미달성 환불·VIP 보상)을 버튼 한 번으로 일괄 실행합니다.</p>
            <form action="AdminStatusAction.wa" method="post" onsubmit="return confirm('켜져 있는 AI 자동화 규칙을 지금 한 번에 실행할까요?');">
                <input type="hidden" name="cmd" value="RUN_AUTOPILOT_ALL">
                <input type="hidden" name="tab" value="dashboard">
                <button type="submit" class="adm-btn adm-btn-mint" style="width:100%; justify-content:center;">
                    <i class="fa-solid fa-bolt"></i> 지금 자동 운영 실행
                </button>
            </form>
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

        <!-- 비개발자용 AI 음성 + 명령 실행형 비서 바 -->
        <section class="adm-ai-hero">
            <div class="adm-ai-hero-top">
                <div class="adm-ai-title">
                    <i class="fa-solid fa-sparkles" style="color:#00c4c4;"></i>
                    <span>AI 음성 · 실행 비서에게 말하거나 입력해 보세요</span>
                    <span class="adm-ai-badge"><%= hasGeminiKey ? "Gemini AI 연결됨" : "자체 AI 엔진 가동 중" %></span>
                </div>
                <form action="AdminStatusAction.wa" method="post" style="display:flex; gap:8px; flex-wrap:wrap;">
                    <input type="hidden" name="cmd" value="RUN_AUTOPILOT_ALL">
                    <input type="hidden" name="tab" value="<%= esc(activeTab) %>">
                    <button type="button" class="adm-btn adm-btn-purple" onclick="readDailyBriefing()">
                        <i class="fa-solid fa-volume-high"></i> 오늘 브리핑 듣기
                    </button>
                    <button type="submit" class="adm-btn adm-btn-mint">
                        <i class="fa-solid fa-wand-magic-sparkles"></i> AI 추천 작업 한 번에 처리
                    </button>
                    <button type="button" class="adm-btn adm-btn-outline" onclick="switchTab('system', 'sys-4')">
                        <i class="fa-solid fa-key"></i> AI 엔진 설정
                    </button>
                </form>
            </div>

            <div class="adm-ai-ask-row">
                <button type="button" id="aiMicBtn" class="adm-btn adm-btn-mic" onclick="toggleVoiceInput()" title="클릭 후 한국어로 명령하세요">
                    <i class="fa-solid fa-microphone"></i> <span id="aiMicLabel">음성 명령</span>
                </button>
                <input type="text" id="aiQuestionInput" class="adm-ai-input"
                       placeholder="예: 심사 대기 상품 승인해줘 / 수정 신청 승인해줘 / 미답변 문의 답장해줘 / 오늘 매출 얼마야?"
                       onkeydown="if(event.key==='Enter') askAiAssistant()">
                <button type="button" class="adm-btn adm-btn-blue" onclick="askAiAssistant()">
                    <i class="fa-solid fa-paper-plane"></i> 지시 / 질문
                </button>
            </div>

            <div class="adm-voice-controls">
                <label class="adm-voice-toggle">
                    <input type="checkbox" id="ttsEnabledChk" checked>
                    <span>🔊 AI 답변 목소리로 듣기</span>
                </label>
                <label class="adm-voice-toggle" title="켜두면 승인·답변·정산·VIP 지급 같은 명령을 말하자마자 즉시 실행합니다(환불·취소 삭제 제외)">
                    <input type="checkbox" id="autoExecChk">
                    <span>⚡ 말로 바로 실행 (안전 작업 자동 처리)</span>
                </label>
                <button type="button" class="adm-ai-chip" onclick="stopSpeaking()">🔇 말하기 중지</button>
                <span id="voiceStatusText" style="color:#63e6be; font-weight:700;"></span>
            </div>

            <div class="adm-ai-chips">
                <button type="button" class="adm-ai-chip" onclick="quickAsk('심사 대기 중인 안전한 프로젝트 전부 승인해줘')">✅ 안전 프로젝트 일괄 승인</button>
                <button type="button" class="adm-ai-chip" onclick="quickAsk('판매자 수정 신청 안전 건 전부 승인해줘')">✏️ 수정 신청 일괄 승인</button>
                <button type="button" class="adm-ai-chip" onclick="quickAsk('미답변 고객 문의 AI가 다 답장해줘')">💬 미답변 문의 일괄 답변</button>
                <button type="button" class="adm-ai-chip" onclick="quickAsk('마감된 프로젝트 정산 승인 돌려줘')">💰 마감 프로젝트 일괄 정산</button>
                <button type="button" class="adm-ai-chip" onclick="quickAsk('결제 내역 엑셀로 다운로드해줘')">📥 매출 엑셀 다운로드</button>
                <button type="button" class="adm-ai-chip" onclick="quickAsk('오늘 매출이랑 평균 결제 금액 알려줘')">📊 오늘 매출·객단가</button>
            </div>

            <div id="aiReplyBox" class="adm-ai-reply"></div>
        </section>


        <!-- =================================================================
             [1. 대시보드 및 통계] (4개 세부 기능)
             ================================================================= -->
        <section class="adm-section" id="sec-dashboard">
            <div class="adm-sec-header">
                <h2>📊 1. 대시보드 및 통계</h2>
                <a href="Admin.wa?mode=exportCsv&target=orders" class="adm-btn adm-btn-green">
                    <i class="fa-solid fa-file-excel"></i> 전체 매출 엑셀(CSV) 저장
                </a>
            </div>
            <div class="adm-sub-tabs">
                <button type="button" class="adm-sub-btn" id="subbtn-dash-1" onclick="switchSub('dashboard','dash-1')">1-1. 실시간 종합 브리핑</button>
                <button type="button" class="adm-sub-btn" id="subbtn-dash-2" onclick="switchSub('dashboard','dash-2')">1-2. 3분할 차트</button>
                <button type="button" class="adm-sub-btn" id="subbtn-dash-3" onclick="switchSub('dashboard','dash-3')">1-3. 카테고리 · 결제수단 분석</button>
                <button type="button" class="adm-sub-btn" id="subbtn-dash-4" onclick="switchSub('dashboard','dash-4')">1-4. 조회 전환율 리포트</button>
            </div>

            <!-- 1-1. 실시간 종합 브리핑 -->
            <div class="adm-sub-panel" id="sub-dash-1">
                <div class="adm-kpi-grid">
                    <div class="adm-kpi" onclick="switchTab('settlement','settle-1')">
                        <div class="adm-kpi-label">누적 펀딩 결제 매출</div>
                        <div class="adm-kpi-val" style="color:#00a2a2;"><%= nf.format(stat.getTotalGmv()) %>원</div>
                        <div class="adm-kpi-sub">총 주문 <%= nf.format(stat.getTotalOrders()) %>건</div>
                    </div>
                    <div class="adm-kpi" onclick="switchTab('settlement','settle-1')">
                        <div class="adm-kpi-label">플랫폼 수익 (수수료 20%)</div>
                        <div class="adm-kpi-val" style="color:#3182f6;"><%= nf.format(stat.getPlatformFee()) %>원</div>
                        <div class="adm-kpi-sub">메이커 정산(80%): <%= nf.format(stat.getMakerSettlement()) %>원</div>
                    </div>
                    <div class="adm-kpi" onclick="switchTab('projects','<%= stat.getChangeReqProjects() > 0 ? "proj-5" : "proj-1" %>')">
                        <div class="adm-kpi-label">심사 대기 / 수정·취소 신청</div>
                        <div class="adm-kpi-val" style="color:#f08c00;"><%= totalReviewTodo %>건</div>
                        <div class="adm-kpi-sub">신규 <%= stat.getPendingProjects() %>건 · 수정 <%= stat.getEditReqProjects() %> · 취소 <%= stat.getCancelReqProjects() %></div>
                    </div>
                    <div class="adm-kpi" onclick="switchTab('cs','cs-1')">
                        <div class="adm-kpi-label">미답변 고객 문의</div>
                        <div class="adm-kpi-val" style="color:#7950f2;"><%= stat.getWaitingQnaCount() %>건</div>
                        <div class="adm-kpi-sub">전체 리뷰 <%= stat.getTotalComments() %>건</div>
                    </div>
                    <div class="adm-kpi" onclick="switchTab('orders','ord-4')">
                        <div class="adm-kpi-label">이상 거래 주의 / 환불</div>
                        <div class="adm-kpi-val" style="color:#f03e3e;"><%= anomalyOrders.size() %>건</div>
                        <div class="adm-kpi-sub">환불 <%= stat.getRefundCount() %>건 (<%= nf.format(stat.getRefundedAmount()) %>원)</div>
                    </div>
                    <div class="adm-kpi" onclick="switchTab('dashboard','dash-4')">
                        <div class="adm-kpi-label">조회 대비 구매 전환율</div>
                        <div class="adm-kpi-val"><%= stat.getConversionRate() %>%</div>
                        <div class="adm-kpi-sub">상세페이지 조회 <%= nf.format(stat.getTotalViews()) %>회</div>
                    </div>
                </div>

                <!-- AI 오늘의 운영 브리핑 -->
                <div class="adm-card">
                    <div class="adm-card-head">
                        <h3 class="adm-card-title"><i class="fa-solid fa-newspaper" style="color:#00c4c4;"></i> AI 오늘의 운영 브리핑 (쉬운 요약)</h3>
                        <span class="adm-pill pill-ok">실시간 DB 자동 분석</span>
                    </div>
                    <ul class="adm-brief-list" id="aiBriefingList">
                        <% for (String line : aiBriefing) { %>
                            <li><%= esc(line) %></li>
                        <% } %>
                    </ul>
                </div>

                <!-- 비개발자용 자동화 스위치 제어판 -->
                <div class="adm-card">
                    <div class="adm-card-head">
                        <h3 class="adm-card-title"><i class="fa-solid fa-toggle-on" style="color:#3182f6;"></i> 자동화 오토파일럿 스위치 설정</h3>
                        <span style="font-size:12px; color:#6b7684;">스위치를 켜두면 [AI 추천 작업 한 번에 처리] 시 시스템이 알아서 처리합니다.</span>
                    </div>
                    <div class="adm-switch-grid">
                        <% for (Map.Entry<String, String[]> entry : autoConfigs.entrySet()) {
                            String key = entry.getKey();
                            if ("GEMINI_API_KEY".equals(key)) continue;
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
                </div>
            </div>

            <!-- 1-2. 3분할 차트 -->
            <div class="adm-sub-panel" id="sub-dash-2">
                <div class="adm-grid-3">
                    <div class="adm-card">
                        <div class="adm-card-head"><h3 class="adm-card-title">① 펀딩 라이프사이클 3단계</h3></div>
                        <div style="height:240px;"><canvas id="chartLifecycle"></canvas></div>
                    </div>
                    <div class="adm-card">
                        <div class="adm-card-head"><h3 class="adm-card-title">② 일별 매출 · 수수료(20%) 추이</h3></div>
                        <div style="height:240px;"><canvas id="chartDailyTrend"></canvas></div>
                    </div>
                    <div class="adm-card">
                        <div class="adm-card-head"><h3 class="adm-card-title">③ 플랫폼(20%) vs 메이커(80%) 수익</h3></div>
                        <div style="height:240px;"><canvas id="chartRevenueSplit"></canvas></div>
                    </div>
                </div>
            </div>

            <!-- 1-3. 카테고리 / 결제수단 분석 -->
            <div class="adm-sub-panel" id="sub-dash-3">
                <div class="adm-grid-2">
                    <div class="adm-card">
                        <div class="adm-card-head"><h3 class="adm-card-title">카테고리별 누적 펀딩액</h3></div>
                        <div style="height:240px;"><canvas id="chartCategory"></canvas></div>
                    </div>
                    <div class="adm-card">
                        <div class="adm-card-head"><h3 class="adm-card-title">결제수단별 이용 현황</h3></div>
                        <div style="height:240px;"><canvas id="chartPayMethod"></canvas></div>
                    </div>
                </div>
                <div class="adm-card">
                    <div class="adm-card-head"><h3 class="adm-card-title">카테고리별 성과 상세표</h3></div>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead><tr><th>카테고리</th><th>프로젝트 수</th><th>누적 펀딩액</th><th>평균 달성률</th><th>총 서포터</th></tr></thead>
                            <tbody>
                                <% for (String[] c : categoryStats) { %>
                                    <tr>
                                        <td><strong><%= esc(c[0]) %></strong></td>
                                        <td><%= c[1] %>건</td>
                                        <td style="font-weight:800; color:#00a2a2;"><%= nf.format(parseLongSafe(c[2])) %>원</td>
                                        <td><%= c[3] %>%</td>
                                        <td><%= nf.format(parseIntSafe(c[4])) %>명</td>
                                    </tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <!-- 1-4. 조회 전환율 리포트 -->
            <div class="adm-sub-panel" id="sub-dash-4">
                <div class="adm-card">
                    <div class="adm-card-head">
                        <h3 class="adm-card-title">프로젝트별 상세조회 → 구매 전환율 리포트 (TOP 20)</h3>
                        <span class="adm-pill pill-info">조회 대비 결제 비율 자동 계산</span>
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead><tr><th>ID</th><th>프로젝트명</th><th>카테고리</th><th>조회수</th><th>결제건수</th><th>전환율</th><th>결제액</th></tr></thead>
                            <tbody>
                                <% if (conversionReport.isEmpty()) { %>
                                    <tr><td colspan="7" style="text-align:center; padding:28px; color:#868e96;">아직 집계된 조회/결제 전환 데이터가 없습니다.</td></tr>
                                <% } else { for (String[] r : conversionReport) { %>
                                    <tr>
                                        <td>#<%= r[0] %></td>
                                        <td><a href="Detail.wa?id=<%= r[0] %>" style="font-weight:700; color:#191f28; text-decoration:none;"><%= esc(r[1]) %></a></td>
                                        <td><%= esc(r[2]) %></td>
                                        <td><%= r[3] %>회</td>
                                        <td><%= r[4] %>건</td>
                                        <td><span class="adm-pill pill-ok"><%= r[5] %>%</span></td>
                                        <td style="font-weight:800;"><%= nf.format(parseLongSafe(r[6])) %>원</td>
                                    </tr>
                                <% }} %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
        </section>


        <!-- =================================================================
             [2. 프로젝트 심사] (신규 심사 · 진행 중 · 공정 · 반려 · 수정/취소 신청)
             ================================================================= -->
        <section class="adm-section" id="sec-projects">
            <div class="adm-sec-header">
                <h2>📋 2. 프로젝트 심사 및 공정 관리</h2>
                <form action="AdminStatusAction.wa" method="post" onsubmit="return confirm('AI 점수 85점 이상인 안전 대기 프로젝트 <%= aiSafePendingCount %>건을 모두 승인할까요?');">
                    <input type="hidden" name="cmd" value="AUTO_APPROVE_SAFE">
                    <input type="hidden" name="tab" value="projects">
                    <input type="hidden" name="sub" value="proj-1">
                    <button type="submit" class="adm-btn adm-btn-mint">
                        <i class="fa-solid fa-robot"></i> AI 안전 프로젝트 일괄 승인 (<%= aiSafePendingCount %>건)
                    </button>
                </form>
            </div>
            <div class="adm-sub-tabs">
                <button type="button" class="adm-sub-btn" id="subbtn-proj-1" onclick="switchSub('projects','proj-1')">2-1. 신규 개설 심사 (AI 채점)</button>
                <button type="button" class="adm-sub-btn" id="subbtn-proj-2" onclick="switchSub('projects','proj-2')">2-2. 진행 중 모니터링</button>
                <button type="button" class="adm-sub-btn" id="subbtn-proj-3" onclick="switchSub('projects','proj-3')">2-3. 마감 · 제작 공정</button>
                <button type="button" class="adm-sub-btn" id="subbtn-proj-4" onclick="switchSub('projects','proj-4')">2-4. 반려 이력 관리</button>
                <button type="button" class="adm-sub-btn" id="subbtn-proj-5" onclick="switchSub('projects','proj-5')">
                    2-5. 수정 · 취소 신청 승인
                    <% if (stat.getChangeReqProjects() > 0) { %>
                        <span class="adm-pill pill-bad" style="margin-left:4px;"><%= stat.getChangeReqProjects() %></span>
                    <% } %>
                </button>
            </div>

            <!-- 2-1. 신규 개설 심사 -->
            <div class="adm-sub-panel" id="sub-proj-1">
                <div class="adm-card">
                    <div class="adm-toolbar">
                        <div style="display:flex; gap:6px; flex-wrap:wrap;">
                            <a href="Admin.wa?tab=projects&sub=proj-1&filter=ALL" class="adm-btn adm-btn-sm <%= "ALL".equals(filter) ? "adm-btn-dark" : "adm-btn-outline" %>">전체</a>
                            <a href="Admin.wa?tab=projects&sub=proj-1&filter=PENDING" class="adm-btn adm-btn-sm <%= "PENDING".equals(filter) ? "adm-btn-amber" : "adm-btn-outline" %>">심사 대기 (<%= stat.getPendingProjects() %>)</a>
                            <a href="Admin.wa?tab=projects&sub=proj-1&filter=EDIT_REQ" class="adm-btn adm-btn-sm <%= "EDIT_REQ".equals(filter) ? "adm-btn-purple" : "adm-btn-outline" %>">✏️ 수정신청 (<%= stat.getEditReqProjects() %>)</a>
                            <a href="Admin.wa?tab=projects&sub=proj-1&filter=CANCEL_REQ" class="adm-btn adm-btn-sm <%= "CANCEL_REQ".equals(filter) ? "adm-btn-red" : "adm-btn-outline" %>">🚫 취소신청 (<%= stat.getCancelReqProjects() %>)</a>
                            <a href="Admin.wa?tab=projects&sub=proj-1&filter=APPROVED" class="adm-btn adm-btn-sm <%= "APPROVED".equals(filter) ? "adm-btn-green" : "adm-btn-outline" %>">승인 완료</a>
                            <a href="Admin.wa?tab=projects&sub=proj-1&filter=REJECTED" class="adm-btn adm-btn-sm <%= "REJECTED".equals(filter) ? "adm-btn-red" : "adm-btn-outline" %>">반려됨</a>
                        </div>
                        <input type="text" class="adm-search" placeholder="🔍 프로젝트명, 메이커, 카테고리 검색..." oninput="filterTable('tbl-proj-1', this.value)">
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table" id="tbl-proj-1">
                            <thead>
                                <tr>
                                    <th>ID</th><th>상태</th><th>AI 적합도</th><th>프로젝트 / AI 검토 요약</th><th>메이커</th><th>등록일</th><th>관리</th>
                                </tr>
                            </thead>
                            <tbody>
                                <% for (ProductDTO p : adminList) {
                                    String[] ai = aiProjectScores.get(p.getId());
                                    int score = ai != null ? parseIntSafe(ai[0]) : 85;
                                    String grade = ai != null ? ai[1] : "안전";
                                    String summary = ai != null ? ai[2] : "검증 통과";
                                    String rejectDraft = ai != null ? ai[3] : "";
                                    String regDate = createdDates.get(p.getId());
                                    if (regDate == null) regDate = "-";
                                    String scorePill = score >= 85 ? "pill-ok" : (score >= 65 ? "pill-warn" : "pill-bad");
                                    String stPill = "APPROVED".equalsIgnoreCase(p.getStatus()) ? "pill-ok"
                                                  : ("PENDING".equalsIgnoreCase(p.getStatus()) ? "pill-warn"
                                                  : ("EDIT_REQ".equalsIgnoreCase(p.getStatus()) ? "pill-purple" : "pill-bad"));
                                %>
                                    <tr>
                                        <td>#<%= p.getId() %></td>
                                        <td><span class="adm-pill <%= stPill %>"><%= statusKo(p.getStatus()) %></span></td>
                                        <td><span class="adm-pill <%= scorePill %>"><%= score %>점 (<%= grade %>)</span></td>
                                        <td>
                                            <a href="Detail.wa?id=<%= p.getId() %>" style="font-weight:800; color:#191f28; text-decoration:none;"><%= esc(p.getTitle()) %></a>
                                            <div style="font-size:11.5px; color:#6b7684; margin-top:3px;">AI 메모: <%= esc(summary) %></div>
                                        </td>
                                        <td><%= esc(p.getMaker()) %></td>
                                        <td style="font-size:12px; color:#6b7684; white-space:nowrap;"><%= esc(regDate) %></td>
                                        <td style="white-space:nowrap;">
                                            <% if ("CANCEL_REQ".equalsIgnoreCase(p.getStatus()) || "EDIT_REQ".equalsIgnoreCase(p.getStatus())) { %>
                                                <button type="button" class="adm-btn adm-btn-sm adm-btn-purple" onclick="switchSub('projects','proj-5')">신청 처리 →</button>
                                            <% } else { %>
                                                <form action="AdminStatusAction.wa" method="post" style="display:inline;">
                                                    <input type="hidden" name="cmd" value="PROJECT_STATUS">
                                                    <input type="hidden" name="tab" value="projects">
                                                    <input type="hidden" name="sub" value="proj-1">
                                                    <input type="hidden" name="filter" value="<%= esc(filter) %>">
                                                    <input type="hidden" name="productId" value="<%= p.getId() %>">
                                                    <button type="submit" name="action" value="APPROVED" class="adm-btn adm-btn-sm adm-btn-green">승인</button>
                                                </form>
                                                <button type="button" class="adm-btn adm-btn-sm adm-btn-amber"
                                                        data-pid="<%= p.getId() %>"
                                                        data-title="<%= esc(p.getTitle()) %>"
                                                        data-draft="<%= esc(rejectDraft) %>"
                                                        data-sub="proj-1"
                                                        onclick="openRejectModal(this)">반려</button>
                                            <% } %>
                                            <form action="AdminStatusAction.wa" method="post" style="display:inline;" onsubmit="return confirm('영구 삭제하시겠습니까?');">
                                                <input type="hidden" name="cmd" value="PROJECT_DELETE">
                                                <input type="hidden" name="tab" value="projects">
                                                <input type="hidden" name="sub" value="proj-1">
                                                <input type="hidden" name="productId" value="<%= p.getId() %>">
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

            <!-- 2-2. 진행 중 모니터링 -->
            <div class="adm-sub-panel" id="sub-proj-2">
                <div class="adm-card">
                    <div class="adm-card-head">
                        <h3 class="adm-card-title">펀딩 진행 중 프로젝트 실시간 달성률 모니터링</h3>
                        <input type="text" class="adm-search" placeholder="🔍 진행 중 프로젝트 검색..." oninput="filterTable('tbl-proj-2', this.value)">
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table" id="tbl-proj-2">
                            <thead><tr><th>ID</th><th>프로젝트명</th><th>메이커</th><th>남은 기간</th><th>목표액 / 누적액</th><th>달성률</th><th>서포터</th></tr></thead>
                            <tbody>
                                <% for (ProductDTO p : allProjects) {
                                    if (!"APPROVED".equalsIgnoreCase(p.getStatus()) || p.getRemainingDay() <= 0) continue;
                                    int barW = Math.min(100, Math.max(4, p.getAchievementRate()));
                                %>
                                    <tr>
                                        <td>#<%= p.getId() %></td>
                                        <td><a href="Detail.wa?id=<%= p.getId() %>" style="font-weight:700; color:#191f28; text-decoration:none;"><%= esc(p.getTitle()) %></a></td>
                                        <td><%= esc(p.getMaker()) %></td>
                                        <td><span class="adm-pill pill-info">D-<%= p.getRemainingDay() %>일</span></td>
                                        <td><%= nf.format(p.getTargetAmount()) %>원 / <strong style="color:#00a2a2;"><%= nf.format(p.getTotalAmount()) %>원</strong></td>
                                        <td style="min-width:130px;">
                                            <strong><%= p.getAchievementRate() %>%</strong>
                                            <div class="adm-progress"><div class="adm-progress-bar" style="width:<%= barW %>%"></div></div>
                                        </td>
                                        <td><%= nf.format(p.getSupporters()) %>명</td>
                                    </tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <!-- 2-3. 마감 · 제작 공정 (STEP1 ~ STEP4) -->
            <div class="adm-sub-panel" id="sub-proj-3">
                <div class="adm-card">
                    <div class="adm-card-head">
                        <h3 class="adm-card-title">마감 프로젝트 리워드 제작 공정 제어 (1단계 ~ 4단계)</h3>
                        <span class="adm-pill pill-purple">실시간 DB 반영</span>
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead><tr><th>ID</th><th>프로젝트명</th><th>달성률</th><th>현재 공정 단계</th><th>공정 단계 변경</th></tr></thead>
                            <tbody>
                                <% for (ProductDTO p : allProjects) {
                                    if (!"APPROVED".equalsIgnoreCase(p.getStatus())) continue;
                                    String[] meta = projectMetaMap.get(p.getId());
                                    String step = (meta != null) ? meta[1] : "STEP1";
                                %>
                                    <tr>
                                        <td>#<%= p.getId() %></td>
                                        <td><strong><%= esc(p.getTitle()) %></strong> <span style="font-size:11.5px; color:#868e96;">(남은일수: <%= p.getRemainingDay() %>일)</span></td>
                                        <td><span class="adm-pill <%= p.getAchievementRate() >= 100 ? "pill-ok" : "pill-warn" %>"><%= p.getAchievementRate() %>%</span></td>
                                        <td><span class="adm-pill pill-info"><%= stepLabel(step) %></span></td>
                                        <td>
                                            <form action="AdminStatusAction.wa" method="post" style="display:flex; gap:6px; align-items:center;">
                                                <input type="hidden" name="cmd" value="PROJECT_STEP">
                                                <input type="hidden" name="tab" value="projects">
                                                <input type="hidden" name="sub" value="proj-3">
                                                <input type="hidden" name="productId" value="<%= p.getId() %>">
                                                <select name="prodStep" class="adm-select" style="width:170px;">
                                                    <option value="STEP1" <%= "STEP1".equals(step) ? "selected" : "" %>>1단계: 결제 확정</option>
                                                    <option value="STEP2" <%= "STEP2".equals(step) ? "selected" : "" %>>2단계: 리워드 제작 중</option>
                                                    <option value="STEP3" <%= "STEP3".equals(step) ? "selected" : "" %>>3단계: 검수 · 포장</option>
                                                    <option value="STEP4" <%= "STEP4".equals(step) ? "selected" : "" %>>4단계: 배송 완료</option>
                                                </select>
                                                <button type="submit" class="adm-btn adm-btn-sm adm-btn-blue">단계 저장</button>
                                            </form>
                                        </td>
                                    </tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <!-- 2-4. 반려 이력 관리 -->
            <div class="adm-sub-panel" id="sub-proj-4">
                <div class="adm-card">
                    <div class="adm-card-head"><h3 class="adm-card-title">반려된 프로젝트 및 보완 사유 이력</h3></div>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead><tr><th>ID</th><th>프로젝트명</th><th>메이커</th><th>반려 사유</th><th>재심사 조치</th></tr></thead>
                            <tbody>
                                <% int rejCnt = 0;
                                   for (ProductDTO p : allProjects) {
                                       if (!"REJECTED".equalsIgnoreCase(p.getStatus())) continue;
                                       rejCnt++;
                                       String[] meta = projectMetaMap.get(p.getId());
                                       String reason = (meta != null && !meta[0].isEmpty()) ? meta[0] : "운영 기준 미충족 (사유 미입력)";
                                %>
                                    <tr>
                                        <td>#<%= p.getId() %></td>
                                        <td><strong><%= esc(p.getTitle()) %></strong></td>
                                        <td><%= esc(p.getMaker()) %></td>
                                        <td style="color:#c92a2a;"><%= esc(reason) %></td>
                                        <td style="white-space:nowrap;">
                                            <form action="AdminStatusAction.wa" method="post" style="display:inline;">
                                                <input type="hidden" name="cmd" value="PROJECT_STATUS">
                                                <input type="hidden" name="tab" value="projects">
                                                <input type="hidden" name="sub" value="proj-4">
                                                <input type="hidden" name="productId" value="<%= p.getId() %>">
                                                <button type="submit" name="action" value="APPROVED" class="adm-btn adm-btn-sm adm-btn-green">승인 복구</button>
                                                <button type="submit" name="action" value="PENDING" class="adm-btn adm-btn-sm adm-btn-outline">심사대기 전환</button>
                                            </form>
                                        </td>
                                    </tr>
                                <% }
                                   if (rejCnt == 0) { %>
                                    <tr><td colspan="5" style="text-align:center; padding:28px; color:#868e96;">현재 반려된 프로젝트가 없습니다.</td></tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <!-- 2-5. 판매자 프로젝트 수정 · 취소(삭제) 신청 승인 + DB 변경 기록 -->
            <div class="adm-sub-panel" id="sub-proj-5">
                <!-- [기존 카드 유지] 수정 · 취소 신청 심사 -->
                <div class="adm-card">
                    <div class="adm-card-head">
                        <h3 class="adm-card-title">🛠️ 판매자 프로젝트 수정 · 취소 신청 심사</h3>
                        <div style="display:flex; gap:8px; align-items:center; flex-wrap:wrap;">
                            <span class="adm-pill pill-purple">수정 신청 <%= stat.getEditReqProjects() %>건</span>
                            <span class="adm-pill pill-bad">취소 신청 <%= stat.getCancelReqProjects() %>건</span>
                            <form action="AdminStatusAction.wa" method="post" onsubmit="return confirm('AI 점수 85점 이상인 안전한 수정 신청 건의 수정 권한을 일괄 승인할까요?');">
                                <input type="hidden" name="cmd" value="AUTO_APPROVE_EDIT">
                                <input type="hidden" name="tab" value="projects">
                                <input type="hidden" name="sub" value="proj-5">
                                <button type="submit" class="adm-btn adm-btn-sm adm-btn-mint">
                                    <i class="fa-solid fa-robot"></i> AI 안전 수정신청 일괄 승인
                                </button>
                            </form>
                        </div>
                    </div>

                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead>
                                <tr>
                                    <th>ID</th>
                                    <th>신청 유형</th>
                                    <th>AI 검토 점수</th>
                                    <th>프로젝트 제목 · 핵심 스토리</th>
                                    <th>메이커</th>
                                    <th>모금 · 서포터 현황</th>
                                    <th style="text-align:center;">관리자 승인 처리</th>
                                </tr>
                            </thead>
                            <tbody>
                                <% int chgCnt = 0;
                                   for (ProductDTO p : allProjects) {
                                       boolean isEditReq = "EDIT_REQ".equalsIgnoreCase(p.getStatus());
                                       boolean isCancelReq = "CANCEL_REQ".equalsIgnoreCase(p.getStatus());
                                       if (!isEditReq && !isCancelReq) continue;
                                       chgCnt++;
                                       String[] ai = aiProjectScores.get(p.getId());
                                       int score = ai != null ? parseIntSafe(ai[0]) : 85;
                                       String grade = ai != null ? ai[1] : "안전";
                                       String rejectDraft = ai != null ? ai[3] : "";
                                       String scorePill = score >= 85 ? "pill-ok" : (score >= 65 ? "pill-warn" : "pill-bad");
                                %>
                                    <tr>
                                        <td>#<%= p.getId() %></td>
                                        <td>
                                            <% if (isEditReq) { %>
                                                <span class="adm-pill pill-purple">✏️ 수정 권한 신청</span>
                                            <% } else { %>
                                                <span class="adm-pill pill-bad">🚫 취소 신청</span>
                                            <% } %>
                                        </td>
                                        <td><span class="adm-pill <%= scorePill %>"><%= score %>점 (<%= grade %>)</span></td>
                                        <td>
                                            <a href="Detail.wa?id=<%= p.getId() %>" style="font-weight:800; color:#191f28; text-decoration:none;"><%= esc(p.getTitle()) %></a>
                                            <div style="font-size:12px; color:#495057; margin-top:4px; max-width:360px; line-height:1.4;">
                                                스토리: <%= esc(p.getCoreMessage()) %>
                                            </div>
                                        </td>
                                        <td><%= esc(p.getMaker()) %></td>
                                        <td style="white-space:nowrap;">
                                            <strong><%= nf.format(p.getTotalAmount()) %>원</strong>
                                            <div style="font-size:11.5px; color:#6b7684;">서포터 <%= p.getSupporters() %>명 · D-<%= p.getRemainingDay() %>일</div>
                                        </td>
                                        <td style="white-space:nowrap; text-align:center;">
                                            <% if (isEditReq) { %>
                                                <form action="AdminStatusAction.wa" method="post" style="display:inline;">
                                                    <input type="hidden" name="cmd" value="EDIT_APPROVE">
                                                    <input type="hidden" name="tab" value="projects">
                                                    <input type="hidden" name="sub" value="proj-5">
                                                    <input type="hidden" name="productId" value="<%= p.getId() %>">
                                                    <button type="submit" class="adm-btn adm-btn-sm adm-btn-green">🔓 수정 권한 승인</button>
                                                </form>
                                                <button type="button" class="adm-btn adm-btn-sm adm-btn-amber"
                                                        data-pid="<%= p.getId() %>"
                                                        data-title="<%= esc(p.getTitle()) %>"
                                                        data-draft="<%= esc(rejectDraft.isEmpty() ? "수정 요청하신 내용 보완 후 다시 신청해 주세요." : rejectDraft) %>"
                                                        data-sub="proj-5"
                                                        onclick="openRejectModal(this)">❌ 수정 반려</button>
                                            <% } else { %>
                                                <form action="AdminStatusAction.wa" method="post" style="display:inline;"
                                                      onsubmit="return confirm('이 프로젝트의 취소 신청을 승인할까요?\n기존 서포터 결제 건이 자동 환불되며, 취소 기록은 DB와 마이페이지에 보존됩니다.');">
                                                    <input type="hidden" name="cmd" value="CANCEL_APPROVE">
                                                    <input type="hidden" name="tab" value="projects">
                                                    <input type="hidden" name="sub" value="proj-5">
                                                    <input type="hidden" name="productId" value="<%= p.getId() %>">
                                                    <button type="submit" class="adm-btn adm-btn-sm adm-btn-red">🚫 취소 승인(기록보존)</button>
                                                </form>
                                                <form action="AdminStatusAction.wa" method="post" style="display:inline;">
                                                    <input type="hidden" name="cmd" value="CANCEL_REJECT">
                                                    <input type="hidden" name="tab" value="projects">
                                                    <input type="hidden" name="sub" value="proj-5">
                                                    <input type="hidden" name="productId" value="<%= p.getId() %>">
                                                    <input type="hidden" name="rejectReason" value="진행 중인 서포터 보호를 위해 취소 신청이 거절되었습니다.">
                                                    <button type="submit" class="adm-btn adm-btn-sm adm-btn-outline">↩️ 취소 거절(유지)</button>
                                                </form>
                                            <% } %>
                                        </td>
                                    </tr>
                                <% }
                                   if (chgCnt == 0) { %>
                                    <tr>
                                        <td colspan="7" style="text-align:center; padding:32px; color:#868e96;">
                                            현재 접수된 판매자 프로젝트 수정 · 취소 신청이 없습니다.
                                        </td>
                                    </tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                </div>

                <!-- [신규 카드 추가] DB 영구 보존: 프로젝트 수정 · 취소 전체 기록 -->
                <div class="adm-card">
                    <div class="adm-card-head">
                        <h3 class="adm-card-title">🗂️ 프로젝트 수정 · 취소 DB 변경 기록 (영구 보존)</h3>
                        <span class="adm-pill pill-info">금액 · 종료일 변경 전/후 자동 기록</span>
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead>
                                <tr>
                                    <th>기록ID</th>
                                    <th>프로젝트</th>
                                    <th>구분</th>
                                    <th>처리자</th>
                                    <th>목표액 / 펀딩액 변경</th>
                                    <th>종료일 / 남은기간 변경</th>
                                    <th>상세 메모</th>
                                    <th>일시</th>
                                </tr>
                            </thead>
                            <tbody>
                                <% if (projectHistories.isEmpty()) { %>
                                    <tr><td colspan="8" style="text-align:center; padding:24px; color:#868e96;">아직 기록된 수정·취소 이력이 없습니다.</td></tr>
                                <% } else { for (String[] h : projectHistories) {
                                    String act = h[2];
                                    String actPill = "EDIT_APPLIED".equals(act) ? "pill-ok"
                                                   : ("EDIT_ALLOWED".equals(act) ? "pill-info"
                                                   : ("CANCEL_APPROVED".equals(act) ? "pill-bad" : "pill-warn"));
                                %>
                                    <tr>
                                        <td>#<%= h[0] %></td>
                                        <td><strong>#<%= h[1] %></strong> <%= esc(h[5]) %></td>
                                        <td><span class="adm-pill <%= actPill %>"><%= esc(act) %></span></td>
                                        <td><%= esc(h[3]) %></td>
                                        <td style="font-size:12px;">
                                            목표: <%= nf.format(parseLongSafe(h[6])) %> → <strong><%= nf.format(parseLongSafe(h[7])) %>원</strong><br>
                                            모금: <%= nf.format(parseLongSafe(h[8])) %> → <strong style="color:#00a2a2;"><%= nf.format(parseLongSafe(h[9])) %>원</strong>
                                        </td>
                                        <td style="font-size:12px; white-space:nowrap;">
                                            <%= esc(h[12]) %>(D-<%= h[10] %>) → <strong><%= esc(h[13]) %>(D-<%= h[11] %>)</strong>
                                        </td>
                                        <td style="font-size:12px; color:#495057;"><%= esc(h[14]) %></td>
                                        <td style="font-size:12px; color:#6b7684; white-space:nowrap;"><%= esc(h[15]) %></td>
                                    </tr>
                                <% }} %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
        </section>


        <!-- =================================================================
             [3. 정산 관리] (4개 세부 기능)
             ================================================================= -->
        <section class="adm-section" id="sec-settlement">
            <div class="adm-sec-header">
                <h2>💰 3. 정산 관리 (수수료 20% · 메이커 80%)</h2>
                <div style="display:flex; gap:8px; flex-wrap:wrap;">
                    <form action="AdminStatusAction.wa" method="post" onsubmit="return confirm('마감·달성 완료 프로젝트를 일괄 정산 승인할까요?');">
                        <input type="hidden" name="cmd" value="AUTO_SETTLE_ALL">
                        <input type="hidden" name="tab" value="settlement">
                        <input type="hidden" name="sub" value="settle-2">
                        <button type="submit" class="adm-btn adm-btn-mint"><i class="fa-solid fa-robot"></i> AI 마감 건 일괄 정산</button>
                    </form>
                    <a href="Admin.wa?mode=exportCsv&target=settlement" class="adm-btn adm-btn-green"><i class="fa-solid fa-file-excel"></i> 정산 장부 엑셀</a>
                </div>
            </div>
            <div class="adm-sub-tabs">
                <button type="button" class="adm-sub-btn" id="subbtn-settle-1" onclick="switchSub('settlement','settle-1')">3-1. 플랫폼 수수료 장부</button>
                <button type="button" class="adm-sub-btn" id="subbtn-settle-2" onclick="switchSub('settlement','settle-2')">3-2. 메이커 정산 승인</button>
                <button type="button" class="adm-sub-btn" id="subbtn-settle-3" onclick="switchSub('settlement','settle-3')">3-3. 정산 명세서 발행</button>
                <button type="button" class="adm-sub-btn" id="subbtn-settle-4" onclick="switchSub('settlement','settle-4')">3-4. 미달성 일괄 환불</button>
            </div>

            <!-- 3-1. 플랫폼 수수료 장부 -->
            <div class="adm-sub-panel" id="sub-settle-1">
                <div class="adm-kpi-grid">
                    <div class="adm-kpi"><div class="adm-kpi-label">전체 정산 대상 펀딩액</div><div class="adm-kpi-val"><%= nf.format(stat.getTotalGmv()) %>원</div></div>
                    <div class="adm-kpi"><div class="adm-kpi-label">플랫폼 수수료 수익 (20%)</div><div class="adm-kpi-val" style="color:#3182f6;"><%= nf.format(stat.getPlatformFee()) %>원</div></div>
                    <div class="adm-kpi"><div class="adm-kpi-label">메이커 지급 예정·완료액 (80%)</div><div class="adm-kpi-val" style="color:#0ca678;"><%= nf.format(stat.getMakerSettlement()) %>원</div></div>
                </div>
                <div class="adm-card">
                    <div class="adm-card-head"><h3 class="adm-card-title">프로젝트별 수수료(20%) · 메이커 정산(80%) 원장</h3></div>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead><tr><th>ID</th><th>프로젝트명</th><th>메이커</th><th>확정 모금액</th><th>수수료(20%)</th><th>메이커 지급(80%)</th><th>상태</th></tr></thead>
                            <tbody>
                                <% for (String[] s : settlementList) {
                                    String stPill = "SETTLED".equals(s[10]) ? "pill-ok" : ("REFUNDED".equals(s[10]) ? "pill-bad" : "pill-warn");
                                    String stTxt = "SETTLED".equals(s[10]) ? "정산완료" : ("REFUNDED".equals(s[10]) ? "일괄환불" : "정산대기");
                                %>
                                    <tr>
                                        <td>#<%= s[0] %></td>
                                        <td><strong><%= esc(s[1]) %></strong></td>
                                        <td><%= esc(s[2]) %></td>
                                        <td><%= nf.format(parseLongSafe(s[4])) %>원</td>
                                        <td style="color:#3182f6; font-weight:800;"><%= nf.format(parseLongSafe(s[6])) %>원</td>
                                        <td style="color:#0ca678; font-weight:800;"><%= nf.format(parseLongSafe(s[7])) %>원</td>
                                        <td><span class="adm-pill <%= stPill %>"><%= stTxt %></span></td>
                                    </tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <!-- 3-2. 메이커 정산 승인 -->
            <div class="adm-sub-panel" id="sub-settle-2">
                <div class="adm-card">
                    <div class="adm-card-head"><h3 class="adm-card-title">메이커 80% 정산 승인 대기 · 완료 목록</h3></div>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead><tr><th>ID</th><th>프로젝트 / 메이커</th><th>달성률</th><th>지급액(80%)</th><th>정산일시</th><th>승인 처리</th></tr></thead>
                            <tbody>
                                <% for (String[] s : settlementList) {
                                    boolean settled = "SETTLED".equals(s[10]);
                                    boolean refunded = "REFUNDED".equals(s[10]);
                                %>
                                    <tr>
                                        <td>#<%= s[0] %></td>
                                        <td><strong><%= esc(s[1]) %></strong><div style="font-size:12px; color:#6b7684;">메이커: <%= esc(s[2]) %></div></td>
                                        <td><%= s[5] %>%</td>
                                        <td style="font-weight:900; color:#0ca678;"><%= nf.format(parseLongSafe(s[7])) %>원</td>
                                        <td style="font-size:12px; color:#6b7684;"><%= esc(s[11]) %></td>
                                        <td>
                                            <% if (settled) { %>
                                                <span class="adm-pill pill-ok">정산 지급 완료</span>
                                            <% } else if (refunded) { %>
                                                <span class="adm-pill pill-bad">환불 종료</span>
                                            <% } else { %>
                                                <form action="AdminStatusAction.wa" method="post">
                                                    <input type="hidden" name="cmd" value="SETTLE_APPROVE">
                                                    <input type="hidden" name="tab" value="settlement">
                                                    <input type="hidden" name="sub" value="settle-2">
                                                    <input type="hidden" name="productId" value="<%= s[0] %>">
                                                    <button type="submit" class="adm-btn adm-btn-sm adm-btn-green">80% 정산 승인</button>
                                                </form>
                                            <% } %>
                                        </td>
                                    </tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <!-- 3-3. 정산 명세서 -->
            <div class="adm-sub-panel" id="sub-settle-3">
                <div class="adm-card">
                    <div class="adm-card-head"><h3 class="adm-card-title">메이커 정산 명세서 발급 (인쇄 / PDF 저장)</h3></div>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead><tr><th>ID</th><th>프로젝트명</th><th>메이커</th><th>총 펀딩액</th><th>공제 수수료(20%)</th><th>실지급액(80%)</th><th>명세서</th></tr></thead>
                            <tbody>
                                <% for (String[] s : settlementList) { %>
                                    <tr>
                                        <td>#<%= s[0] %></td>
                                        <td><strong><%= esc(s[1]) %></strong></td>
                                        <td><%= esc(s[2]) %></td>
                                        <td><%= nf.format(parseLongSafe(s[4])) %>원</td>
                                        <td>- <%= nf.format(parseLongSafe(s[6])) %>원</td>
                                        <td style="font-weight:900; color:#0ca678;"><%= nf.format(parseLongSafe(s[7])) %>원</td>
                                        <td>
                                            <button type="button" class="adm-btn adm-btn-sm adm-btn-outline"
                                                    data-id="<%= s[0] %>"
                                                    data-title="<%= esc(s[1]) %>"
                                                    data-maker="<%= esc(s[2]) %>"
                                                    data-total="<%= nf.format(parseLongSafe(s[4])) %>"
                                                    data-fee="<%= nf.format(parseLongSafe(s[6])) %>"
                                                    data-payout="<%= nf.format(parseLongSafe(s[7])) %>"
                                                    data-status="<%= esc(s[10]) %>"
                                                    data-date="<%= esc(s[11]) %>"
                                                    onclick="openStatementModal(this)">📄 명세서 보기</button>
                                        </td>
                                    </tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <!-- 3-4. 미달성 일괄 환불 -->
            <div class="adm-sub-panel" id="sub-settle-4">
                <div class="adm-card">
                    <div class="adm-card-head">
                        <h3 class="adm-card-title">목표 미달성(100% 미만) 프로젝트 일괄 환불</h3>
                        <form action="AdminStatusAction.wa" method="post" onsubmit="return confirm('마감 시점 목표 미달성 프로젝트를 모두 일괄 환불할까요?');">
                            <input type="hidden" name="cmd" value="AUTO_REFUND_ALL">
                            <input type="hidden" name="tab" value="settlement">
                            <input type="hidden" name="sub" value="settle-4">
                            <button type="submit" class="adm-btn adm-btn-red"><i class="fa-solid fa-rotate-left"></i> AI 미달성 마감 건 일괄 환불</button>
                        </form>
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead><tr><th>ID</th><th>프로젝트명</th><th>달성률</th><th>남은 일수</th><th>결제 건수</th><th>일괄 환불</th></tr></thead>
                            <tbody>
                                <% int unfCnt = 0;
                                   for (String[] s : settlementList) {
                                       if (parseIntSafe(s[5]) >= 100) continue;
                                       unfCnt++;
                                %>
                                    <tr>
                                        <td>#<%= s[0] %></td>
                                        <td><strong><%= esc(s[1]) %></strong></td>
                                        <td><span class="adm-pill pill-bad"><%= s[5] %>% (미달성)</span></td>
                                        <td><%= parseIntSafe(s[8]) <= 0 ? "마감됨" : "D-" + s[8] + "일" %></td>
                                        <td><%= s[12] %>건</td>
                                        <td>
                                            <% if ("REFUNDED".equals(s[10])) { %>
                                                <span class="adm-pill pill-gray">일괄 환불 완료</span>
                                            <% } else { %>
                                                <form action="AdminStatusAction.wa" method="post" onsubmit="return confirm('이 프로젝트의 모든 서포터 결제를 일괄 환불할까요?');">
                                                    <input type="hidden" name="cmd" value="BULK_REFUND">
                                                    <input type="hidden" name="tab" value="settlement">
                                                    <input type="hidden" name="sub" value="settle-4">
                                                    <input type="hidden" name="productId" value="<%= s[0] %>">
                                                    <button type="submit" class="adm-btn adm-btn-sm adm-btn-red">전체 환불 실행</button>
                                                </form>
                                            <% } %>
                                        </td>
                                    </tr>
                                <% }
                                   if (unfCnt == 0) { %>
                                    <tr><td colspan="6" style="text-align:center; padding:28px; color:#868e96;">현재 목표 미달성 상태인 프로젝트가 없습니다.</td></tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
        </section>


        <!-- =================================================================
             [4. 주문 및 결제 관제] (4개 세부 기능)
             ================================================================= -->
        <section class="adm-section" id="sec-orders">
            <div class="adm-sec-header">
                <h2>💳 4. 주문 및 결제 관제</h2>
                <a href="Admin.wa?mode=exportCsv&target=orders" class="adm-btn adm-btn-green"><i class="fa-solid fa-file-excel"></i> 주문 전체 CSV</a>
            </div>
            <div class="adm-sub-tabs">
                <button type="button" class="adm-sub-btn" id="subbtn-ord-1" onclick="switchSub('orders','ord-1')">4-1. 실시간 결제 스트림</button>
                <button type="button" class="adm-sub-btn" id="subbtn-ord-2" onclick="switchSub('orders','ord-2')">4-2. 환불 내역</button>
                <button type="button" class="adm-sub-btn" id="subbtn-ord-3" onclick="switchSub('orders','ord-3')">4-3. 배송지 조회</button>
                <button type="button" class="adm-sub-btn" id="subbtn-ord-4" onclick="switchSub('orders','ord-4')">4-4. 이상 거래(FDS) 모니터링</button>
            </div>

            <!-- 4-1. 실시간 결제 스트림 -->
            <div class="adm-sub-panel" id="sub-ord-1">
                <div class="adm-card">
                    <div class="adm-toolbar">
                        <h3 class="adm-card-title">전체 실시간 결제 스트림 (<%= orderLogs.size() %>건)</h3>
                        <input type="text" class="adm-search" placeholder="🔍 주문번호, 서포터, 프로젝트 검색..." oninput="filterTable('tbl-ord-1', this.value)">
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table" id="tbl-ord-1">
                            <thead><tr><th>주문번호</th><th>일시</th><th>서포터</th><th>프로젝트 / 리워드</th><th>금액</th><th>결제수단</th><th>상태</th><th>제어</th></tr></thead>
                            <tbody>
                                <% for (String[] o : orderLogs) {
                                    boolean isRef = "REFUNDED".equalsIgnoreCase(o[9]) || "CANCELLED".equalsIgnoreCase(o[9]) || "CANCELED".equalsIgnoreCase(o[9]);
                                %>
                                    <tr>
                                        <td>#<%= o[0] %></td>
                                        <td style="font-size:12px; color:#6b7684; white-space:nowrap;"><%= esc(o[10]) %></td>
                                        <td><strong><%= esc(o[2]) %></strong> <span style="font-size:11.5px; color:#868e96;">(<%= esc(o[1]) %>)</span></td>
                                        <td><strong><%= esc(o[4]) %></strong><div style="font-size:11.5px; color:#6b7684;"><%= esc(o[5]) %> (<%= o[6] %>개)</div></td>
                                        <td style="font-weight:800;"><%= nf.format(parseLongSafe(o[7])) %>원</td>
                                        <td><%= esc(o[8]) %></td>
                                        <td><span class="adm-pill <%= isRef ? "pill-bad" : "pill-ok" %>"><%= isRef ? "환불/취소" : "결제완료" %></span></td>
                                        <td>
                                            <form action="AdminStatusAction.wa" method="post">
                                                <input type="hidden" name="cmd" value="ORDER_STATUS">
                                                <input type="hidden" name="tab" value="orders">
                                                <input type="hidden" name="sub" value="ord-1">
                                                <input type="hidden" name="orderId" value="<%= o[0] %>">
                                                <input type="hidden" name="payStatus" value="<%= isRef ? "SUCCESS" : "REFUNDED" %>">
                                                <button type="submit" class="adm-btn adm-btn-sm <%= isRef ? "adm-btn-outline" : "adm-btn-red" %>">
                                                    <%= isRef ? "결제복구" : "환불처리" %>
                                                </button>
                                            </form>
                                        </td>
                                    </tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <!-- 4-2. 환불 내역 -->
            <div class="adm-sub-panel" id="sub-ord-2">
                <div class="adm-card">
                    <div class="adm-card-head"><h3 class="adm-card-title">취소 · 환불 처리 내역</h3></div>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead><tr><th>주문번호</th><th>결제일시</th><th>서포터</th><th>프로젝트</th><th>환불금액</th><th>상태</th></tr></thead>
                            <tbody>
                                <% int rCnt = 0;
                                   for (String[] o : orderLogs) {
                                       boolean isRef = "REFUNDED".equalsIgnoreCase(o[9]) || "CANCELLED".equalsIgnoreCase(o[9]) || "CANCELED".equalsIgnoreCase(o[9]);
                                       if (!isRef) continue;
                                       rCnt++;
                                %>
                                    <tr>
                                        <td>#<%= o[0] %></td>
                                        <td><%= esc(o[10]) %></td>
                                        <td><%= esc(o[2]) %> (<%= esc(o[1]) %>)</td>
                                        <td><%= esc(o[4]) %></td>
                                        <td style="color:#c92a2a; font-weight:800;"><%= nf.format(parseLongSafe(o[7])) %>원</td>
                                        <td><span class="adm-pill pill-bad">환불 완료</span></td>
                                    </tr>
                                <% }
                                   if (rCnt == 0) { %>
                                    <tr><td colspan="6" style="text-align:center; padding:28px; color:#868e96;">환불·취소된 주문이 없습니다.</td></tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <!-- 4-3. 배송지 조회 -->
            <div class="adm-sub-panel" id="sub-ord-3">
                <div class="adm-card">
                    <div class="adm-toolbar">
                        <h3 class="adm-card-title">서포터 리워드 배송지 통합 조회</h3>
                        <input type="text" class="adm-search" placeholder="🔍 수령인, 주소, 프로젝트 검색..." oninput="filterTable('tbl-ord-3', this.value)">
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table" id="tbl-ord-3">
                            <thead><tr><th>주문번호</th><th>수령인</th><th>프로젝트 / 리워드</th><th>수량</th><th>배송지 주소</th></tr></thead>
                            <tbody>
                                <% for (String[] o : orderLogs) { %>
                                    <tr>
                                        <td>#<%= o[0] %></td>
                                        <td><strong><%= esc(o[2]) %></strong></td>
                                        <td><%= esc(o[4]) %> <span style="font-size:11.5px; color:#6b7684;">(<%= esc(o[5]) %>)</span></td>
                                        <td><%= o[6] %>개</td>
                                        <td><%= esc(o[11]) %></td>
                                    </tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <!-- 4-4. 이상 거래(FDS) 모니터링 -->
            <div class="adm-sub-panel" id="sub-ord-4">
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
                                                <input type="hidden" name="tab" value="orders">
                                                <input type="hidden" name="sub" value="ord-4">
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
             [5. 회원 및 메이커 CRM] (4개 세부 기능)
             ================================================================= -->
        <section class="adm-section" id="sec-crm">
            <div class="adm-sec-header">
                <h2>👥 5. 회원 및 메이커 CRM</h2>
                <div style="display:flex; gap:8px;">
                    <form action="AdminStatusAction.wa" method="post" onsubmit="return confirm('누적 결제 10만 원 이상 우수 VIP 서포터에게 감사 포인트(3,000P)와 쿠폰을 자동 지급할까요?');">
                        <input type="hidden" name="cmd" value="AUTO_VIP_REWARD">
                        <input type="hidden" name="tab" value="crm">
                        <input type="hidden" name="sub" value="crm-3">
                        <button type="submit" class="adm-btn adm-btn-purple"><i class="fa-solid fa-gift"></i> AI VIP 감사 보상 자동 지급</button>
                    </form>
                    <a href="Admin.wa?mode=exportCsv&target=members" class="adm-btn adm-btn-green"><i class="fa-solid fa-file-excel"></i> 회원 CSV</a>
                </div>
            </div>
            <div class="adm-sub-tabs">
                <button type="button" class="adm-sub-btn" id="subbtn-crm-1" onclick="switchSub('crm','crm-1')">5-1. 서포터 목록</button>
                <button type="button" class="adm-sub-btn" id="subbtn-crm-2" onclick="switchSub('crm','crm-2')">5-2. 메이커 관리</button>
                <button type="button" class="adm-sub-btn" id="subbtn-crm-3" onclick="switchSub('crm','crm-3')">5-3. 쿠폰 · 포인트 지급</button>
                <button type="button" class="adm-sub-btn" id="subbtn-crm-4" onclick="switchSub('crm','crm-4')">5-4. 악성 유저 제재</button>
            </div>

            <!-- 5-1. 서포터 목록 -->
            <div class="adm-sub-panel" id="sub-crm-1">
                <div class="adm-card">
                    <div class="adm-toolbar">
                        <h3 class="adm-card-title">전체 서포터 목록 (<%= memberList.size() %>명)</h3>
                        <input type="text" class="adm-search" placeholder="🔍 아이디, 이름 검색..." oninput="filterTable('tbl-crm-1', this.value)">
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table" id="tbl-crm-1">
                            <thead><tr><th>아이디</th><th>이름</th><th>등급/권한</th><th>상태</th><th>주문건수</th><th>누적 결제액</th><th>가입일</th></tr></thead>
                            <tbody>
                                <% for (String[] m : memberList) {
                                    long spent = parseLongSafe(m[7]);
                                    String stClass = "ACTIVE".equals(m[3]) ? "pill-ok" : "pill-bad";
                                %>
                                    <tr>
                                        <td><strong><%= esc(m[0]) %></strong></td>
                                        <td><%= esc(m[1]) %> <% if (spent >= 100000L) { %><span class="adm-pill pill-purple">VIP</span><% } %></td>
                                        <td><%= esc(m[2]) %></td>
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

            <!-- 5-2. 메이커 관리 -->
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

            <!-- 5-3. 쿠폰 / 포인트 내역 및 지급 -->
            <div class="adm-sub-panel" id="sub-crm-3">
                <div class="adm-card">
                    <div class="adm-card-head"><h3 class="adm-card-title">회원별 보유 포인트 · 쿠폰 및 즉시 지급</h3></div>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead><tr><th>회원</th><th>보유 포인트</th><th>보유 쿠폰</th><th>누적 펀딩액</th><th>포인트 / 쿠폰 지급</th></tr></thead>
                            <tbody>
                                <% for (String[] m : memberList) { %>
                                    <tr>
                                        <td><strong><%= esc(m[1]) %></strong> (<%= esc(m[0]) %>)</td>
                                        <td style="font-weight:800; color:#3182f6;"><%= nf.format(parseIntSafe(m[4])) %> P</td>
                                        <td><span class="adm-pill pill-info"><%= m[5] %>장</span></td>
                                        <td><%= nf.format(parseLongSafe(m[7])) %>원</td>
                                        <td>
                                            <form action="AdminStatusAction.wa" method="post" style="display:flex; gap:6px; align-items:center;">
                                                <input type="hidden" name="cmd" value="USER_BENEFIT">
                                                <input type="hidden" name="tab" value="crm">
                                                <input type="hidden" name="sub" value="crm-3">
                                                <input type="hidden" name="userId" value="<%= esc(m[0]) %>">
                                                <input type="number" name="addPoint" value="3000" step="1000" class="adm-input" style="width:95px;">
                                                <input type="number" name="addCoupon" value="1" min="0" class="adm-input" style="width:65px;">
                                                <button type="submit" class="adm-btn adm-btn-sm adm-btn-purple">지급</button>
                                            </form>
                                        </td>
                                    </tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <!-- 5-4. 악성 유저 제재 -->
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
        </section>


        <!-- =================================================================
             [6. CS 커뮤니티] (4개 세부 기능)
             ================================================================= -->
        <section class="adm-section" id="sec-cs">
            <div class="adm-sec-header">
                <h2>💬 6. CS 커뮤니티 관제</h2>
                <form action="AdminStatusAction.wa" method="post" onsubmit="return confirm('답변 대기 중인 모든 1:1 문의에 AI 답변을 일괄 등록할까요?');">
                    <input type="hidden" name="cmd" value="AUTO_CS_ANSWER_ALL">
                    <input type="hidden" name="tab" value="cs">
                    <input type="hidden" name="sub" value="cs-1">
                    <button type="submit" class="adm-btn adm-btn-mint"><i class="fa-solid fa-robot"></i> AI 미답변 문의 일괄 자동 답변 (<%= stat.getWaitingQnaCount() %>건)</button>
                </form>
            </div>
            <div class="adm-sub-tabs">
                <button type="button" class="adm-sub-btn" id="subbtn-cs-1" onclick="switchSub('cs','cs-1')">6-1. 문의 모니터링 (AI 답변 초안)</button>
                <button type="button" class="adm-sub-btn" id="subbtn-cs-2" onclick="switchSub('cs','cs-2')">6-2. 리뷰 관리</button>
                <button type="button" class="adm-sub-btn" id="subbtn-cs-3" onclick="switchSub('cs','cs-3')">6-3. 공지 · FAQ 관리</button>
                <button type="button" class="adm-sub-btn" id="subbtn-cs-4" onclick="switchSub('cs','cs-4')">6-4. 분쟁 조정 센터</button>
            </div>

            <!-- 6-1. 문의 모니터링 -->
            <div class="adm-sub-panel" id="sub-cs-1">
                <% for (String[] q : qnaLogs) {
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
                <% } %>
            </div>

            <!-- 6-2. 리뷰 관리 -->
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

            <!-- 6-3. 공지 / FAQ 관리 -->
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

            <!-- 6-4. 분쟁 조정 센터 -->
            <div class="adm-sub-panel" id="sub-cs-4">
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
             [7. 스토어 전시] (4개 세부 기능)
             ================================================================= -->
        <section class="adm-section" id="sec-store">
            <div class="adm-sec-header"><h2>🏪 7. 스토어 전시 관리</h2></div>
            <div class="adm-sub-tabs">
                <button type="button" class="adm-sub-btn" id="subbtn-store-1" onclick="switchSub('store','store-1')">7-1. 히어로 배너</button>
                <button type="button" class="adm-sub-btn" id="subbtn-store-2" onclick="switchSub('store','store-2')">7-2. 실시간 랭킹</button>
                <button type="button" class="adm-sub-btn" id="subbtn-store-3" onclick="switchSub('store','store-3')">7-3. 카테고리 편성</button>
                <button type="button" class="adm-sub-btn" id="subbtn-store-4" onclick="switchSub('store','store-4')">7-4. 알림 발송</button>
            </div>

            <!-- 7-1. 히어로 배너 -->
            <div class="adm-sub-panel" id="sub-store-1">
                <div class="adm-card">
                    <div class="adm-card-head"><h3 class="adm-card-title">메인 히어로 배너 등록</h3></div>
                    <form action="AdminStatusAction.wa" method="post" class="adm-form-grid">
                        <input type="hidden" name="cmd" value="BANNER_ADD">
                        <input type="hidden" name="tab" value="store">
                        <input type="hidden" name="sub" value="store-1">
                        <input type="text" name="title" class="adm-input" placeholder="배너 메인 타이틀" required>
                        <input type="text" name="subtitle" class="adm-input" placeholder="서브 문구">
                        <input type="text" name="imageUrl" class="adm-input" placeholder="이미지 URL">
                        <input type="text" name="linkUrl" class="adm-input" placeholder="이동 링크 (예: ./Main.wa)">
                        <input type="number" name="displayOrder" value="1" min="1" class="adm-input" style="max-width:90px;">
                        <button type="submit" class="adm-btn adm-btn-blue">배너 추가</button>
                    </form>
                </div>
                <div class="adm-card">
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead><tr><th>순서</th><th>배너 제목 / 문구</th><th>링크</th><th>노출 상태</th><th>관리</th></tr></thead>
                            <tbody>
                                <% for (String[] b : bannerList) {
                                    boolean act = "1".equals(b[6]);
                                %>
                                    <tr>
                                        <td><strong>#<%= b[5] %></strong></td>
                                        <td><strong><%= esc(b[1]) %></strong><div style="font-size:12px; color:#6b7684;"><%= esc(b[2]) %></div></td>
                                        <td style="font-size:12px; color:#3182f6;"><%= esc(b[4]) %></td>
                                        <td><span class="adm-pill <%= act ? "pill-ok" : "pill-gray" %>"><%= act ? "노출 ON" : "숨김 OFF" %></span></td>
                                        <td style="white-space:nowrap;">
                                            <form action="AdminStatusAction.wa" method="post" style="display:inline;">
                                                <input type="hidden" name="cmd" value="BANNER_TOGGLE">
                                                <input type="hidden" name="tab" value="store">
                                                <input type="hidden" name="sub" value="store-1">
                                                <input type="hidden" name="bannerId" value="<%= b[0] %>">
                                                <input type="hidden" name="isActive" value="<%= act ? "0" : "1" %>">
                                                <button type="submit" class="adm-btn adm-btn-sm adm-btn-outline"><%= act ? "숨기기" : "노출하기" %></button>
                                            </form>
                                            <form action="AdminStatusAction.wa" method="post" style="display:inline;" onsubmit="return confirm('배너를 삭제할까요?');">
                                                <input type="hidden" name="cmd" value="BANNER_DELETE">
                                                <input type="hidden" name="tab" value="store">
                                                <input type="hidden" name="sub" value="store-1">
                                                <input type="hidden" name="bannerId" value="<%= b[0] %>">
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

            <!-- 7-2. 실시간 랭킹 -->
            <div class="adm-sub-panel" id="sub-store-2">
                <div class="adm-card">
                    <div class="adm-card-head"><h3 class="adm-card-title">🏆 실시간 인기 펀딩 랭킹 TOP 20</h3></div>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead><tr><th>순위</th><th>카테고리</th><th>프로젝트명</th><th>메이커</th><th>누적 모금액</th><th>서포터</th><th>달성률</th></tr></thead>
                            <tbody>
                                <% int rk = 1; for (ProductDTO p : topRankingList) { %>
                                    <tr>
                                        <td><span class="adm-pill <%= rk <= 3 ? "pill-warn" : "pill-gray" %>"><%= rk++ %>위</span></td>
                                        <td><%= esc(p.getCategory()) %></td>
                                        <td><a href="Detail.wa?id=<%= p.getId() %>" style="font-weight:800; color:#191f28; text-decoration:none;"><%= esc(p.getTitle()) %></a></td>
                                        <td><%= esc(p.getMaker()) %></td>
                                        <td style="font-weight:900; color:#00a2a2;"><%= nf.format(p.getTotalAmount()) %>원</td>
                                        <td><%= nf.format(p.getSupporters()) %>명</td>
                                        <td><%= p.getAchievementRate() %>%</td>
                                    </tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <!-- 7-3. 카테고리 편성 -->
            <div class="adm-sub-panel" id="sub-store-3">
                <div class="adm-card">
                    <div class="adm-card-head"><h3 class="adm-card-title">프로젝트 전시 카테고리 즉시 재배치</h3></div>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead><tr><th>ID</th><th>프로젝트명</th><th>현재 카테고리</th><th>카테고리 변경</th></tr></thead>
                            <tbody>
                                <% String[] cats = {"테크·가전", "패션·잡화", "뷰티", "푸드", "홈·리빙", "여행·레저", "스포츠·모빌리티", "캐릭터·굿즈", "반려동물", "기타"};
                                   for (ProductDTO p : allProjects) { %>
                                    <tr>
                                        <td>#<%= p.getId() %></td>
                                        <td><strong><%= esc(p.getTitle()) %></strong></td>
                                        <td><span class="adm-pill pill-info"><%= esc(p.getCategory()) %></span></td>
                                        <td>
                                            <form action="AdminStatusAction.wa" method="post" style="display:flex; gap:6px;">
                                                <input type="hidden" name="cmd" value="CATEGORY_UPDATE">
                                                <input type="hidden" name="tab" value="store">
                                                <input type="hidden" name="sub" value="store-3">
                                                <input type="hidden" name="productId" value="<%= p.getId() %>">
                                                <select name="newCategory" class="adm-select" style="width:160px;">
                                                    <% for (String ct : cats) { %>
                                                        <option value="<%= ct %>" <%= ct.equals(p.getCategory()) ? "selected" : "" %>><%= ct %></option>
                                                    <% } %>
                                                </select>
                                                <button type="submit" class="adm-btn adm-btn-sm adm-btn-blue">변경</button>
                                            </form>
                                        </td>
                                    </tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <!-- 7-4. 알림 발송 -->
            <div class="adm-sub-panel" id="sub-store-4">
                <div class="adm-card">
                    <div class="adm-card-head"><h3 class="adm-card-title">📣 전체 · 타겟 그룹 푸시 알림 발송</h3></div>
                    <form action="AdminStatusAction.wa" method="post">
                        <input type="hidden" name="cmd" value="PUSH_SEND">
                        <input type="hidden" name="tab" value="store">
                        <input type="hidden" name="sub" value="store-4">
                        <div class="adm-form-grid" style="margin-bottom:10px;">
                            <select name="targetGroup" class="adm-select">
                                <option value="ALL">전체 회원</option>
                                <option value="VIP">VIP 서포터</option>
                                <option value="MAKER">입점 메이커 전체</option>
                            </select>
                            <input type="text" name="title" class="adm-input" style="grid-column:span 2;" placeholder="알림 제목 (예: 주말 얼리버드 특가 오픈!)" required>
                        </div>
                        <textarea name="message" class="adm-textarea" placeholder="발송할 알림 본문 내용을 입력하세요." required></textarea>
                        <div style="text-align:right; margin-top:8px;">
                            <button type="submit" class="adm-btn adm-btn-mint">알림 발송하기</button>
                        </div>
                    </form>
                </div>
                <div class="adm-card">
                    <div class="adm-card-head"><h3 class="adm-card-title">최근 발송 이력</h3></div>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead><tr><th>ID</th><th>대상</th><th>제목</th><th>내용</th><th>발송시각</th></tr></thead>
                            <tbody>
                                <% if (pushHistory.isEmpty()) { %>
                                    <tr><td colspan="5" style="text-align:center; padding:24px; color:#868e96;">아직 발송된 알림 이력이 없습니다.</td></tr>
                                <% } else { for (String[] ph : pushHistory) { %>
                                    <tr>
                                        <td>#<%= ph[0] %></td>
                                        <td><span class="adm-pill pill-info"><%= esc(ph[1]) %></span></td>
                                        <td><strong><%= esc(ph[2]) %></strong></td>
                                        <td><%= esc(ph[3]) %></td>
                                        <td style="font-size:12px; color:#6b7684;"><%= esc(ph[5]) %></td>
                                    </tr>
                                <% }} %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
        </section>


        <!-- =================================================================
             [8. 시스템 로그] (4개 세부 기능)
             ================================================================= -->
        <section class="adm-section" id="sec-system">
            <div class="adm-sec-header"><h2>⚙️ 8. 시스템 로그 및 서버 진단</h2></div>
            <div class="adm-sub-tabs">
                <button type="button" class="adm-sub-btn" id="subbtn-sys-1" onclick="switchSub('system','sys-1')">8-1. 상품 조회 로그</button>
                <button type="button" class="adm-sub-btn" id="subbtn-sys-2" onclick="switchSub('system','sys-2')">8-2. 데이터 센터 (백업)</button>
                <button type="button" class="adm-sub-btn" id="subbtn-sys-3" onclick="switchSub('system','sys-3')">8-3. 작업 감사 로그</button>
                <button type="button" class="adm-sub-btn" id="subbtn-sys-4" onclick="switchSub('system','sys-4')">8-4. 서버 신호등 진단 · AI 설정</button>
            </div>

            <!-- 8-1. 상품 조회 로그 -->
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

            <!-- 8-2. 데이터 센터 (원클릭 CSV 백업) -->
            <div class="adm-sub-panel" id="sub-sys-2">
                <div class="adm-card">
                    <div class="adm-card-head"><h3 class="adm-card-title">📦 원클릭 엑셀(CSV) 데이터 백업</h3></div>
                    <div style="display:flex; gap:10px; flex-wrap:wrap;">
                        <a href="Admin.wa?mode=exportCsv&target=orders" class="adm-btn adm-btn-green"><i class="fa-solid fa-download"></i> 결제/주문 전체 백업</a>
                        <a href="Admin.wa?mode=exportCsv&target=settlement" class="adm-btn adm-btn-blue"><i class="fa-solid fa-download"></i> 정산 원장 전체 백업</a>
                        <a href="Admin.wa?mode=exportCsv&target=members" class="adm-btn adm-btn-purple"><i class="fa-solid fa-download"></i> 회원 CRM 전체 백업</a>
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

            <!-- 8-3. 작업 감사 로그 -->
            <div class="adm-sub-panel" id="sub-sys-3">
                <div class="adm-card">
                    <div class="adm-toolbar">
                        <h3 class="adm-card-title">🔒 관리자 · AI 오토파일럿 작업 감사 기록</h3>
                        <a href="Admin.wa?mode=exportCsv&target=audit" class="adm-btn adm-btn-sm adm-btn-outline">감사 로그 CSV</a>
                    </div>
                    <div class="adm-table-wrap">
                        <table class="adm-table">
                            <thead><tr><th>ID</th><th>실행자</th><th>작업유형</th><th>대상</th><th>상세 내용</th><th>일시</th></tr></thead>
                            <tbody>
                                <% if (auditLogs.isEmpty()) { %>
                                    <tr><td colspan="6" style="text-align:center; padding:24px; color:#868e96;">기록된 감사 로그가 없습니다.</td></tr>
                                <% } else { for (String[] lg : auditLogs) { %>
                                    <tr>
                                        <td>#<%= lg[0] %></td>
                                        <td><strong><%= esc(lg[1]) %></strong></td>
                                        <td><span class="adm-pill pill-info"><%= esc(lg[2]) %></span></td>
                                        <td><%= esc(lg[3]) %> (#<%= esc(lg[4]) %>)</td>
                                        <td><%= esc(lg[5]) %></td>
                                        <td style="font-size:12px; color:#6b7684; white-space:nowrap;"><%= esc(lg[6]) %></td>
                                    </tr>
                                <% }} %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <!-- 8-4. 서버 신호등 진단 + Gemini API 키 선택 연동 -->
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
                        <div class="adm-card-head"><h3 class="adm-card-title">🤖 생성형 AI (Gemini) 선택 연동</h3></div>
                        <p style="font-size:13px; color:#6b7684; line-height:1.5; margin-top:0;">
                            API 키를 입력하지 않아도 <strong>자체 AI 자동화 엔진</strong>으로 100% 즉시 작동합니다.<br>
                            더 자연스러운 생성형 AI 답변을 원하실 때만 Gemini API 키를 입력해 저장하세요.
                        </p>
                        <form action="AdminStatusAction.wa" method="post" style="display:flex; gap:8px;">
                            <input type="hidden" name="cmd" value="SAVE_API_KEY">
                            <input type="hidden" name="tab" value="system">
                            <input type="hidden" name="sub" value="sys-4">
                            <input type="password" name="apiKey" class="adm-input" value="<%= esc(savedApiKey) %>" placeholder="Gemini API Key (선택 입력)">
                            <button type="submit" class="adm-btn adm-btn-blue">저장</button>
                        </form>
                    </div>
                </div>
            </div>
        </section>

    </main>
</div>

<!-- 반려 사유 입력 모달 (AI 추천 사유 자동 입력) -->
<div class="adm-modal-backdrop" id="rejectModal">
    <div class="adm-modal">
        <h3 style="margin:0 0 8px;">프로젝트 반려 및 보완 사유 작성</h3>
        <p id="rejectModalTitle" style="font-size:13px; color:#6b7684; margin:0 0 12px;"></p>
        <form action="AdminStatusAction.wa" method="post">
            <input type="hidden" name="cmd" value="PROJECT_STATUS">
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

<!-- 메이커 정산 명세서 모달 -->
<div class="adm-modal-backdrop" id="statementModal">
    <div class="adm-modal">
        <h3 style="margin:0 0 12px;">📄 S-M-L 메이커 정산 명세서</h3>
        <table class="adm-table" style="margin-bottom:16px;">
            <tbody>
                <tr><th>프로젝트</th><td id="stTitle"></td></tr>
                <tr><th>메이커</th><td id="stMaker"></td></tr>
                <tr><th>확정 모금액</th><td id="stTotal"></td></tr>
                <tr><th>플랫폼 수수료 (20%)</th><td id="stFee" style="color:#c92a2a;"></td></tr>
                <tr><th>메이커 실지급액 (80%)</th><td id="stPayout" style="font-weight:900; color:#0ca678; font-size:16px;"></td></tr>
                <tr><th>정산 상태 / 일시</th><td id="stMeta"></td></tr>
            </tbody>
        </table>
        <div style="display:flex; justify-content:flex-end; gap:8px;">
            <button type="button" class="adm-btn adm-btn-blue" onclick="window.print()"><i class="fa-solid fa-print"></i> 인쇄 / PDF</button>
            <button type="button" class="adm-btn adm-btn-outline" onclick="closeModal('statementModal')">닫기</button>
        </div>
    </div>
</div>

<%@ include file="wadiz_footer.jsp" %>

<script>
const INITIAL_TAB = '<%= esc(activeTab) %>';
const INITIAL_SUB = '<%= esc(activeSub) %>';
const LIFECYCLE_DATA = <%= lifecycleJson %>;
const DAILY_TREND_DATA = <%= dailyTrendJson %>;
const CATEGORY_DATA = <%= categoryStatsJson %>;
const PAY_METHOD_DATA = <%= payMethodJson %>;
const TOTAL_FEE = <%= stat.getPlatformFee() %>;
const TOTAL_PAYOUT = <%= stat.getMakerSettlement() %>;

const DEFAULT_SUB = {
    dashboard: 'dash-1',
    projects: 'proj-1',
    settlement: 'settle-1',
    orders: 'ord-1',
    crm: 'crm-1',
    cs: 'cs-1',
    store: 'store-1',
    system: 'sys-1'
};

let chartsRendered = false;

window.addEventListener('DOMContentLoaded', () => {
    const tab = DEFAULT_SUB[INITIAL_TAB] ? INITIAL_TAB : 'dashboard';
    const sub = INITIAL_SUB || DEFAULT_SUB[tab];
    switchTab(tab, sub);
});

function switchTab(tab, sub) {
    document.querySelectorAll('.adm-nav-btn').forEach(el => el.classList.remove('active'));
    document.querySelectorAll('.adm-section').forEach(el => el.classList.remove('active'));

    const nav = document.getElementById('nav-' + tab);
    const sec = document.getElementById('sec-' + tab);
    if (nav) nav.classList.add('active');
    if (sec) sec.classList.add('active');

    switchSub(tab, sub || DEFAULT_SUB[tab]);
}

function switchSub(tab, subId) {
    const sec = document.getElementById('sec-' + tab);
    if (!sec) return;
    sec.querySelectorAll('.adm-sub-btn').forEach(el => el.classList.remove('active'));
    sec.querySelectorAll('.adm-sub-panel').forEach(el => el.classList.remove('active'));

    const btn = document.getElementById('subbtn-' + subId);
    const panel = document.getElementById('sub-' + subId);
    if (btn) btn.classList.add('active');
    if (panel) panel.classList.add('active');

    if ((subId === 'dash-2' || subId === 'dash-3') && !chartsRendered) {
        initDashboardCharts();
        chartsRendered = true;
    }
}

function filterTable(tableId, keyword) {
    const kw = (keyword || '').trim().toLowerCase();
    const tbl = document.getElementById(tableId);
    if (!tbl) return;
    tbl.querySelectorAll('tbody tr').forEach(tr => {
        tr.style.display = tr.textContent.toLowerCase().includes(kw) ? '' : 'none';
    });
}

function escapeHtml(str) {
    return String(str == null ? '' : str)
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;')
        .replace(/'/g, '&#39;');
}

// =========================================================================
// [1. 음성 인식(STT) + 음성 브리핑(TTS) + 2. 명령 실행형 AI 에이전트]
// =========================================================================
let speechRecognition = null;
let isListening = false;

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

function stopSpeaking() {
    if ('speechSynthesis' in window) window.speechSynthesis.cancel();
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

function toggleVoiceInput() {
    const SpeechRec = window.SpeechRecognition || window.webkitSpeechRecognition;
    if (!SpeechRec) {
        alert('현재 브라우저는 음성 인식을 지원하지 않습니다. 크롬(Chrome) 또는 엣지(Edge) 브라우저를 사용해 주세요.');
        return;
    }

    const btn = document.getElementById('aiMicBtn');
    const lbl = document.getElementById('aiMicLabel');
    const statusEl = document.getElementById('voiceStatusText');
    const input = document.getElementById('aiQuestionInput');

    if (isListening && speechRecognition) {
        speechRecognition.stop();
        return;
    }

    stopSpeaking();
    speechRecognition = new SpeechRec();
    speechRecognition.lang = 'ko-KR';
    speechRecognition.interimResults = true;
    speechRecognition.continuous = false;

    speechRecognition.onstart = () => {
        isListening = true;
        btn.classList.add('listening');
        lbl.textContent = '듣는 중...';
        statusEl.textContent = '🎙️ 지금 말씀해 주세요 (예: 심사 대기 상품 승인해줘 / 수정 신청 승인해줘)';
    };

    speechRecognition.onresult = (event) => {
        let transcript = '';
        let isFinal = false;
        for (let i = event.resultIndex; i < event.results.length; i++) {
            transcript += event.results[i][0].transcript;
            if (event.results[i].isFinal) isFinal = true;
        }
        input.value = transcript.trim();
        if (isFinal && input.value) {
            statusEl.textContent = '✅ 인식 완료: "' + input.value + '"';
            askAiAssistant(true);
        }
    };

    speechRecognition.onerror = (e) => {
        statusEl.textContent = '⚠️ 음성 인식 오류 (' + e.error + ') — 마이크 권한을 확인해 주세요.';
    };

    speechRecognition.onend = () => {
        isListening = false;
        btn.classList.remove('listening');
        lbl.textContent = '음성 명령';
    };

    speechRecognition.start();
}

function quickAsk(text) {
    document.getElementById('aiQuestionInput').value = text;
    askAiAssistant(false);
}

function askAiAssistant(fromVoice) {
    const input = document.getElementById('aiQuestionInput');
    const box = document.getElementById('aiReplyBox');
    const q = input.value.trim();
    if (!q) return;

    box.style.display = 'block';
    box.innerHTML = '<i class="fa-solid fa-spinner fa-spin"></i> AI 에이전트가 데이터를 분석하고 실행 계획을 확인 중입니다...';

    fetch('Admin.wa?mode=aiAsk&q=' + encodeURIComponent(q))
        .then(async res => {
            const rawText = await res.text();
            if (!res.ok) {
                throw new Error('HTTP ' + res.status + ' 서버 오류');
            }
            if (!rawText || !rawText.trim()) {
                throw new Error('서버 응답이 비어 있습니다 (Tomcat 재시작 및 Console 확인 필요)');
            }
            try {
                return JSON.parse(rawText);
            } catch (e) {
                throw new Error('JSON 응답 형식 오류 (WadizAdminAction의 aiAsk 분기 확인 필요)');
            }
        })
        .then(data => {
            const tab = data.suggestedTab || 'dashboard';
            const sub = data.suggestedSub || '';
            const isGemini = (data.source === 'GEMINI_AI');
            if (!isGemini && data.debugError) {
                console.warn('Gemini 일시 혼잡으로 로컬 엔진 전환:', data.debugError);
            }

            const badgeHtml = isGemini
                ? '<span class="adm-pill pill-ok" style="margin-right:6px;">✨ 실제 Gemini AI</span>'
                : '<span class="adm-pill pill-info" style="margin-right:6px;">⚡ 빠른 로컬 AI</span>';

            const cmd = data.actionCmd || '';
            const actionLabel = data.actionLabel || '';
            const isDanger = !!data.actionDanger;

            if (cmd === 'READ_BRIEFING') {
                readDailyBriefing();
                return;
            }

            let actionBtnHtml = '';
            if (cmd) {
                const btnClass = isDanger ? 'adm-btn-red' : 'adm-btn-green';
                actionBtnHtml =
                    '<button type="button" class="adm-btn adm-btn-sm ' + btnClass + '" ' +
                    'onclick="executeAiCommand(\'' + escapeHtml(cmd) + '\', ' + isDanger + ', this)">' +
                    escapeHtml(actionLabel) + '</button>';
            }

            const moveBtnHtml =
                '<button type="button" class="adm-btn adm-btn-sm adm-btn-mint" ' +
                'onclick="switchTab(\'' + escapeHtml(tab) + '\', \'' + escapeHtml(sub) + '\')">해당 화면으로 이동 →</button>';

            box.innerHTML =
                '<div style="display:flex; justify-content:space-between; align-items:center; gap:12px; flex-wrap:wrap;">' +
                '<div style="flex:1; min-width:240px;">' + badgeHtml + escapeHtml(data.answer || '') + '</div>' +
                '<div style="display:flex; gap:8px; flex-wrap:wrap;">' + actionBtnHtml + moveBtnHtml + '</div>' +
                '</div>';

            try {
                const autoExec = document.getElementById('autoExecChk') && document.getElementById('autoExecChk').checked;
                if (cmd && autoExec && !isDanger) {
                    executeAiCommand(cmd, false, null);
                } else {
                    speakText(data.answer || '');
                }
            } catch (ttsErr) {
                console.warn('음성 출력 건너뜀:', ttsErr);
            }
        })
        .catch(err => {
            console.error('AI 요청 오류:', err);
            box.textContent = '⚠️ 응답 오류: ' + (err && err.message ? err.message : err);
        });
}

// AI 에이전트 실제 명령 실행 (AJAX -> DB 반영 -> 감사로그 적재 -> 음성 보고 -> 화면 갱신)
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
    if (btnEl) {
        btnEl.disabled = true;
        btnEl.innerHTML = '<i class="fa-solid fa-spinner fa-spin"></i> 처리 중...';
    }

    fetch('Admin.wa?mode=aiExec&cmd=' + encodeURIComponent(cmd), { method: 'POST' })
        .then(res => res.json())
        .then(res => {
            const msg = res.message || '처리가 완료되었습니다.';
            box.innerHTML =
                '<div style="display:flex; justify-content:space-between; align-items:center; gap:12px; flex-wrap:wrap;">' +
                '<div><span class="adm-pill pill-ok" style="margin-right:6px;">🤖 AI 실행 완료</span>' + escapeHtml(msg) + '</div>' +
                '<button type="button" class="adm-btn adm-btn-sm adm-btn-blue" onclick="location.reload()">최신 현황 새로고침</button>' +
                '</div>';
            speakText(msg);

            if (res.ok && res.reload) {
                setTimeout(() => { location.reload(); }, 2600);
            }
        })
        .catch(() => {
            alert('명령 실행 중 오류가 발생했습니다.');
            if (btnEl) btnEl.disabled = false;
        });
}

// 1:1 문의 AI 답변 초안 작성 (AJAX)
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

// 반려 모달 (AI 초안 자동 채우기 + 원래 보던 서브탭 유지)
function openRejectModal(btn) {
    document.getElementById('rejectProductId').value = btn.getAttribute('data-pid');
    document.getElementById('rejectModalSub').value = btn.getAttribute('data-sub') || 'proj-1';
    document.getElementById('rejectModalTitle').textContent = '대상 프로젝트: ' + btn.getAttribute('data-title');
    const draft = btn.getAttribute('data-draft') || '프로젝트 세부 소개 및 리워드 구성 보완 후 재심사를 요청드립니다.';
    document.getElementById('rejectReasonInput').value = draft;
    document.getElementById('rejectModal').classList.add('open');
}

// 정산 명세서 모달
function openStatementModal(btn) {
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

// Chart.js 시각화 초기화
function initDashboardCharts() {
    const c1 = document.getElementById('chartLifecycle');
    if (c1) {
        new Chart(c1, {
            type: 'doughnut',
            data: {
                labels: ['1단계: 심사대기', '2단계: 펀딩진행중', '3단계: 마감·정산', '반려됨'],
                datasets: [{
                    data: [
                        LIFECYCLE_DATA.STAGE1_PENDING || 0,
                        LIFECYCLE_DATA.STAGE2_ACTIVE || 0,
                        LIFECYCLE_DATA.STAGE3_CLOSED || 0,
                        LIFECYCLE_DATA.REJECTED || 0
                    ],
                    backgroundColor: ['#f08c00', '#00c4c4', '#3182f6', '#f03e3e']
                }]
            },
            options: { responsive: true, maintainAspectRatio: false }
        });
    }

    const c2 = document.getElementById('chartDailyTrend');
    if (c2) {
        const labels = DAILY_TREND_DATA.map(r => r[0]);
        const amts = DAILY_TREND_DATA.map(r => Number(r[2] || 0));
        const fees = DAILY_TREND_DATA.map(r => Number(r[3] || 0));
        new Chart(c2, {
            type: 'bar',
            data: {
                labels: labels.length ? labels : ['데이터 없음'],
                datasets: [
                    { label: '결제 매출', data: amts.length ? amts : [0], backgroundColor: 'rgba(0,196,196,0.75)', borderRadius: 6 },
                    { label: '수수료(20%)', data: fees.length ? fees : [0], backgroundColor: 'rgba(49,130,246,0.85)', borderRadius: 6 }
                ]
            },
            options: { responsive: true, maintainAspectRatio: false }
        });
    }

    const c3 = document.getElementById('chartRevenueSplit');
    if (c3) {
        new Chart(c3, {
            type: 'pie',
            data: {
                labels: ['플랫폼 수익 (20%)', '메이커 정산 (80%)'],
                datasets: [{
                    data: [TOTAL_FEE, TOTAL_PAYOUT],
                    backgroundColor: ['#3182f6', '#0ca678']
                }]
            },
            options: { responsive: true, maintainAspectRatio: false }
        });
    }

    const c4 = document.getElementById('chartCategory');
    if (c4) {
        new Chart(c4, {
            type: 'bar',
            data: {
                labels: CATEGORY_DATA.map(r => r[0]),
                datasets: [{
                    label: '누적 펀딩액(원)',
                    data: CATEGORY_DATA.map(r => Number(r[2] || 0)),
                    backgroundColor: '#00c4c4',
                    borderRadius: 6
                }]
            },
            options: { responsive: true, maintainAspectRatio: false, plugins: { legend: { display: false } } }
        });
    }

    const c5 = document.getElementById('chartPayMethod');
    if (c5) {
        new Chart(c5, {
            type: 'doughnut',
            data: {
                labels: PAY_METHOD_DATA.map(r => r[0]),
                datasets: [{
                    data: PAY_METHOD_DATA.map(r => Number(r[1] || 0)),
                    backgroundColor: ['#00c4c4', '#fcc419', '#0ca678', '#3182f6', '#ff6b6b']
                }]
            },
            options: { responsive: true, maintainAspectRatio: false }
        });
    }
}
</script>
</body>
</html>