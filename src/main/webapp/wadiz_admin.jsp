<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.text.NumberFormat, wadiz.product.dto.ProductDTO" %>
<%
    request.setCharacterEncoding("UTF-8");

    List<ProductDTO> list = (List<ProductDTO>) request.getAttribute("adminList");
    if (list == null) {
        String f = request.getParameter("filter");
        response.sendRedirect("Admin.wa" + (f != null ? "?filter=" + f : ""));
        return;
    }

    Map<Integer, String> createdDates = (Map<Integer, String>) request.getAttribute("createdDates");
    if (createdDates == null) createdDates = new HashMap<Integer, String>();

    List<String[]> orderLogs = (List<String[]>) request.getAttribute("orderLogs");
    if (orderLogs == null) orderLogs = new ArrayList<String[]>();

    List<String[]> viewLogs = (List<String[]>) request.getAttribute("viewLogs");
    if (viewLogs == null) viewLogs = new ArrayList<String[]>();

    List<String[]> commentLogs = (List<String[]>) request.getAttribute("commentLogs");
    if (commentLogs == null) commentLogs = new ArrayList<String[]>();

    String filter = (String) request.getAttribute("filter");
    String initialTab = request.getParameter("tab") != null ? request.getParameter("tab") : "projects";
    NumberFormat nf = NumberFormat.getInstance();

    long totalFundingSum = 0;
    int pendingCount = 0;
    int inquiryCount = 0;
    Map<String, Long> categoryAmountMap = new LinkedHashMap<String, Long>();

    for (ProductDTO p : list) {
        totalFundingSum += p.getTotalAmount();
        if ("PENDING".equalsIgnoreCase(p.getStatus())) pendingCount++;

        String cat = p.getCategory() != null ? p.getCategory() : "기타";
        categoryAmountMap.put(cat, categoryAmountMap.getOrDefault(cat, 0L) + p.getTotalAmount());
    }

    for (String[] c : commentLogs) {
        if (c[6] != null && c[6].startsWith("[문의")) inquiryCount++;
    }

    int cardOrderCnt = 0;
    int kakaoOrderCnt = 0;
    int naverOrderCnt = 0;
    int canceledOrderCnt = 0;

    for (String[] o : orderLogs) {
        String method = o[8] != null ? o[8].toUpperCase() : "CARD";
        String status = o[9] != null ? o[9].toUpperCase() : "SUCCESS";
        if ("CANCELED".equals(status)) {
            canceledOrderCnt++;
        } else if (method.contains("KAKAO")) {
            kakaoOrderCnt++;
        } else if (method.contains("NAVER")) {
            naverOrderCnt++;
        } else {
            cardOrderCnt++;
        }
    }

    StringBuilder catLabelsJs = new StringBuilder();
    StringBuilder catDataJs = new StringBuilder();
    int catIdx = 0;
    for (Map.Entry<String, Long> entry : categoryAmountMap.entrySet()) {
        if (catIdx > 0) {
            catLabelsJs.append(",");
            catDataJs.append(",");
        }
        catLabelsJs.append("'").append(entry.getKey().replace("'", "")).append("'");
        catDataJs.append(entry.getValue());
        catIdx++;
    }
%>
<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <title>관리자 통합 관제 센터 - S-M-L</title>
    <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css" />
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <link rel="stylesheet" href="wadiz_style.css?v=12">
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
</head>
<body style="background:#f1f3f5;">

<header class="header-admin">
    <div class="inner" style="max-width:1280px;">
        <div style="font-size:20px; font-weight:900; display:flex; align-items:center; gap:10px;">
            <i class="fa-solid fa-sliders" style="color:#00c4c4;"></i>
            <span>S-M-L ADMIN BACKOFFICE <span style="font-size:14px; font-weight:600; color:#adb5bd;">(심사 · 통합 로그 · 데이터 시각화 센터)</span></span>
        </div>
        <div style="display:flex; gap:16px; align-items:center;">
            <%@ include file="wadiz_notify.jsp" %>
            <a href="Support.wa" style="color:#dee2e6; text-decoration:none; font-weight:700; font-size:13.5px;">🎧 고객센터 관리</a>
            <a href="Maker.wa" style="color:#dee2e6; text-decoration:none; font-weight:700; font-size:13.5px;">🛠️ 메이커 스튜디오</a>
            <a href="Main.wa" style="color:#00c4c4; text-decoration:none; font-weight:800; font-size:14px;">← 메인 스토어로 돌아가기</a>
        </div>
    </div>
</header>

<div class="container" style="max-width:1280px; margin-top:28px;">

    <!-- 상단 4단 KPI 통계 요약 카드 -->
    <div class="admin-kpi-grid" style="display:grid; grid-template-columns:repeat(4, 1fr); gap:18px; margin-bottom:20px;">
        <div class="admin-kpi-card" onclick="switchAdminTab('projects')" style="cursor:pointer; background:#fff; border-radius:14px; padding:20px 22px; border:1px solid #e9ecef; display:flex; justify-content:space-between; align-items:center;">
            <div>
                <div style="font-size:13px; font-weight:700; color:#868e96; margin-bottom:6px;">등록 프로젝트 / 심사대기</div>
                <div style="font-size:22px; font-weight:900; color:#212529;">
                    <%= list.size() %>건 <span style="font-size:15px; color:#f08c00; font-weight:800;">(대기 <%= pendingCount %>건)</span>
                </div>
                <div style="font-size:12px; color:#adb5bd; margin-top:4px;">누적 모금액 <%= nf.format(totalFundingSum) %>원</div>
            </div>
            <div style="width:46px; height:46px; border-radius:12px; background:#fff3bf; color:#f08c00; display:flex; justify-content:center; align-items:center; font-size:19px;">
                <i class="fa-solid fa-folder-open"></i>
            </div>
        </div>

        <div class="admin-kpi-card" onclick="switchAdminTab('orders')" style="cursor:pointer; background:#fff; border-radius:14px; padding:20px 22px; border:1px solid #e9ecef; display:flex; justify-content:space-between; align-items:center;">
            <div>
                <div style="font-size:13px; font-weight:700; color:#868e96; margin-bottom:6px;">누적 구매·결제 로그</div>
                <div style="font-size:22px; font-weight:900; color:#00c4c4;"><%= orderLogs.size() %>건</div>
                <div style="font-size:12px; color:#adb5bd; margin-top:4px;">서포터별 결제 수단·취소 이력</div>
            </div>
            <div style="width:46px; height:46px; border-radius:12px; background:#e6fcf5; color:#00c4c4; display:flex; justify-content:center; align-items:center; font-size:19px;">
                <i class="fa-solid fa-credit-card"></i>
            </div>
        </div>

        <div class="admin-kpi-card" onclick="switchAdminTab('views')" style="cursor:pointer; background:#fff; border-radius:14px; padding:20px 22px; border:1px solid #e9ecef; display:flex; justify-content:space-between; align-items:center;">
            <div>
                <div style="font-size:13px; font-weight:700; color:#868e96; margin-bottom:6px;">실시간 상품 구경(조회) 로그</div>
                <div style="font-size:22px; font-weight:900; color:#1971c2;"><%= viewLogs.size() %>건</div>
                <div style="font-size:12px; color:#adb5bd; margin-top:4px;">사용자별 상세페이지 방문 기록</div>
            </div>
            <div style="width:46px; height:46px; border-radius:12px; background:#e7f5ff; color:#1971c2; display:flex; justify-content:center; align-items:center; font-size:19px;">
                <i class="fa-solid fa-eye"></i>
            </div>
        </div>

        <div class="admin-kpi-card" onclick="switchAdminTab('inquiries')" style="cursor:pointer; background:#fff; border-radius:14px; padding:20px 22px; border:1px solid #e9ecef; display:flex; justify-content:space-between; align-items:center;">
            <div>
                <div style="font-size:13px; font-weight:700; color:#868e96; margin-bottom:6px;">전체 문의 · 리뷰 로그</div>
                <div style="font-size:22px; font-weight:900; color:#2b8a3e;">
                    <%= commentLogs.size() %>건 <span style="font-size:14px; color:#0ca678;">(문의 <%= inquiryCount %>건)</span>
                </div>
                <div style="font-size:12px; color:#adb5bd; margin-top:4px;">1:1 메이커 문의 및 별점 리뷰</div>
            </div>
            <div style="width:46px; height:46px; border-radius:12px; background:#d3f9d8; color:#2b8a3e; display:flex; justify-content:center; align-items:center; font-size:19px;">
                <i class="fa-solid fa-comments"></i>
            </div>
        </div>
    </div>

    <!-- Chart.js 실시간 데이터 시각화 대시보드 -->
    <div class="admin-chart-grid">
        <div class="admin-chart-card">
            <div class="admin-chart-title">
                <span>📊 카테고리별 누적 펀딩 모금액 비중</span>
                <span style="font-size:12px; color:#00c4c4; font-weight:700;">실시간 DB 집계</span>
            </div>
            <div style="height:230px; display:flex; justify-content:center; align-items:center;">
                <canvas id="categoryDoughnutChart"></canvas>
            </div>
        </div>

        <div class="admin-chart-card">
            <div class="admin-chart-title">
                <span>💳 결제 수단별 주문 건수 및 취소 현황</span>
                <span style="font-size:12px; color:#868e96; font-weight:600;">총 <%= orderLogs.size() %>건 분석</span>
            </div>
            <div style="height:230px;">
                <canvas id="paymentMethodBarChart"></canvas>
            </div>
        </div>
    </div>

    <!-- 4대 통합 관제 탭 네비게이션 + 실시간 로그 검색 + 엑셀(CSV) 다운로드 버튼 -->
    <div style="display:flex; justify-content:space-between; align-items:center; border-bottom:2px solid #dee2e6; margin-bottom:20px; gap:12px; flex-wrap:wrap;">
        <div class="mypage-tabs" style="border-bottom:none; margin-bottom:0;">
            <button type="button" class="mypage-tab-btn" id="adm-btn-projects" onclick="switchAdminTab('projects')">
                📦 1. 프로젝트 심사 · 등록일시 (<%= list.size() %>)
            </button>
            <button type="button" class="mypage-tab-btn" id="adm-btn-orders" onclick="switchAdminTab('orders')">
                💳 2. 사용자 구매·결제 로그 (<%= orderLogs.size() %>)
            </button>
            <button type="button" class="mypage-tab-btn" id="adm-btn-views" onclick="switchAdminTab('views')">
                👀 3. 사용자 상품 구경(조회) 로그 (<%= viewLogs.size() %>)
            </button>
            <button type="button" class="mypage-tab-btn" id="adm-btn-inquiries" onclick="switchAdminTab('inquiries')">
                💬 4. 전체 문의 · 리뷰 로그 (<%= commentLogs.size() %>)
            </button>
        </div>

        <!-- 검색창 + 엑셀 다운로드 버튼 -->
        <div style="display:flex; align-items:center; gap:8px; margin-bottom:6px;">
            <input type="text" id="adminLogSearchInput" oninput="filterAdminTables()" placeholder="🔍 사용자, 아이디, 상품명 검색..." 
                   style="width:230px; padding:9px 14px; border:1.5px solid #ced4da; border-radius:20px; font-size:13px; outline:none; background:#fff;">
            <button type="button" class="btn-excel-dl" onclick="exportActiveTabToCsv()">
                <i class="fa-solid fa-file-excel"></i> 엑셀(CSV) 다운로드
            </button>
        </div>
    </div>

    <!-- [탭 1] 프로젝트 심사 및 등록 일시 현황 -->
    <div class="mypage-tab-content" id="adm-tab-projects">
        <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:14px;">
            <div class="filter-bar" style="margin-bottom:0;">
                <a href="Admin.wa?filter=ALL&tab=projects" class="filter-btn <%= "ALL".equals(filter) ? "active" : "" %>">전체 프로젝트</a>
                <a href="Admin.wa?filter=PENDING&tab=projects" class="filter-btn <%= "PENDING".equals(filter) ? "active" : "" %>">⏳ 심사 대기중</a>
                <a href="Admin.wa?filter=APPROVED&tab=projects" class="filter-btn <%= "APPROVED".equals(filter) ? "active" : "" %>">✅ 승인 완료</a>
                <a href="Admin.wa?filter=REJECTED&tab=projects" class="filter-btn <%= "REJECTED".equals(filter) ? "active" : "" %>">❌ 반려됨</a>
            </div>
            <div style="font-size:12.5px; color:#868e96; font-weight:600;">
                📌 우측 상단 <strong>[엑셀(CSV) 다운로드]</strong> 클릭 시 현재 목록이 파일로 저장됩니다.
            </div>
        </div>

        <table class="admin-table" id="table-projects">
            <thead>
                <tr>
                    <th style="width:80px; white-space:nowrap;">ID</th>
                    <th style="width:95px; white-space:nowrap;">상태</th>
                    <th style="width:110px; white-space:nowrap;">카테고리</th>
                    <th>프로젝트 제목</th>
                    <th style="width:130px; white-space:nowrap;">메이커</th>
                    <th style="width:140px; white-space:nowrap;">등록 일시</th>
                    <th style="width:165px; white-space:nowrap;">누적 펀딩액 (달성률)</th>
                    <th class="no-export" style="width:180px; white-space:nowrap; text-align:center;">심사 및 관리 액션</th>
                </tr>
            </thead>
            <tbody>
                <% for (ProductDTO p : list) { 
                    String regDate = createdDates.get(p.getId());
                    if (regDate == null) regDate = "2026-10-15 09:00";
                %>
                    <tr class="searchable-row">
                        <td style="font-weight:700; color:#868e96; white-space:nowrap;">#<%= p.getId() %></td>
                        <td style="white-space:nowrap;"><span class="badge <%= p.getStatus() %>"><%= p.getStatus() %></span></td>
                        <td style="white-space:nowrap; font-weight:600; color:#495057;"><%= p.getCategory() %></td>
                        <td>
                            <a href="Detail.wa?id=<%= p.getId() %>" style="font-weight:700; color:#212529; text-decoration:none;">
                                <%= p.getTitle() %>
                            </a>
                        </td>
                        <td style="white-space:nowrap; color:#495057;"><%= p.getMaker() %></td>
                        <td style="white-space:nowrap; font-size:12.5px; color:#868e96;"><%= regDate %></td>
                        <td style="font-weight:800; color:#00c4c4; white-space:nowrap;"><%= nf.format(p.getTotalAmount()) %>원 (<%= nf.format(p.getAchievementRate()) %>%)</td>
                        <td class="no-export" style="white-space:nowrap; text-align:center;">
                            <form action="AdminStatusAction.wa" method="post" style="display:inline;">
                                <input type="hidden" name="productId" value="<%= p.getId() %>">
                                <input type="hidden" name="filter" value="<%= filter %>">
                                <button type="submit" name="action" value="APPROVED" class="btn-act btn-ok">승인</button>
                                <button type="submit" name="action" value="REJECTED" class="btn-act btn-no">반려</button>
                                <button type="submit" name="action" value="DELETE" class="btn-act btn-del" onclick="return confirm('정말 삭제하시겠습니까?');">삭제</button>
                            </form>
                        </td>
                    </tr>
                <% } %>
            </tbody>
        </table>
    </div>

    <!-- [탭 2] 전체 사용자 펀딩 구매 · 결제 로그 -->
    <div class="mypage-tab-content" id="adm-tab-orders">
        <table class="admin-table" id="table-orders">
            <thead>
                <tr>
                    <th style="width:85px; white-space:nowrap;">주문번호</th>
                    <th style="width:140px; white-space:nowrap;">결제 일시</th>
                    <th style="width:140px; white-space:nowrap;">구매자 (ID)</th>
                    <th>구입한 프로젝트 및 선택 리워드</th>
                    <th style="width:70px; white-space:nowrap; text-align:center;">수량</th>
                    <th style="width:120px; white-space:nowrap;">결제 금액</th>
                    <th style="width:150px; white-space:nowrap;">결제 수단</th>
                    <th style="width:100px; white-space:nowrap; text-align:center;">결제 상태</th>
                </tr>
            </thead>
            <tbody>
                <% if (orderLogs.isEmpty()) { %>
                    <tr><td colspan="8" style="text-align:center; padding:40px; color:#868e96;">아직 기록된 구매·결제 로그가 없습니다.</td></tr>
                <% } else { 
                    for (String[] o : orderLogs) { 
                        boolean isCanceled = "CANCELED".equalsIgnoreCase(o[9]);
                %>
                    <tr class="searchable-row" style="<%= isCanceled ? "background:#f8f9fa; opacity:0.7;" : "" %>">
                        <td style="font-weight:800; color:#495057; white-space:nowrap;">#<%= o[0] %></td>
                        <td style="font-size:12.5px; color:#868e96; white-space:nowrap;"><%= o[10] %></td>
                        <td style="white-space:nowrap;">
                            <strong style="color:#212529;"><%= o[2] %></strong>
                            <span style="font-size:12px; color:#868e96;">(<%= o[1] %>)</span>
                        </td>
                        <td>
                            <a href="Detail.wa?id=<%= o[3] %>" style="font-weight:700; color:#212529; text-decoration:none; display:block;">
                                <%= o[4] %>
                            </a>
                            <div style="font-size:12px; color:#495057; margin-top:2px;">
                                옵션: <%= o[5] %> | 배송지: <%= o[11] %>
                            </div>
                        </td>
                        <td style="text-align:center; font-weight:700; white-space:nowrap;"><%= o[6] %>개</td>
                        <td style="font-weight:900; white-space:nowrap; <%= isCanceled ? "color:#adb5bd; text-decoration:line-through;" : "color:#00c4c4;" %>">
                            <%= nf.format(Long.parseLong(o[7])) %>원
                        </td>
                        <td style="font-size:12.5px; font-weight:700; color:#495057; white-space:nowrap;"><%= o[8] %></td>
                        <td style="text-align:center; white-space:nowrap;">
                            <% if (isCanceled) { %>
                                <span class="badge REJECTED">환불완료</span>
                            <% } else { %>
                                <span class="badge APPROVED">결제완료</span>
                            <% } %>
                        </td>
                    </tr>
                <%  }
                   } %>
            </tbody>
        </table>
    </div>

    <!-- [탭 3] 전체 사용자 실시간 상품 구경(조회) 로그 -->
    <div class="mypage-tab-content" id="adm-tab-views">
        <table class="admin-table" id="table-views">
            <thead>
                <tr>
                    <th style="width:85px; white-space:nowrap;">로그 ID</th>
                    <th style="width:160px; white-space:nowrap;">조회(방문) 시각</th>
                    <th style="width:160px; white-space:nowrap;">구경한 사용자 (ID)</th>
                    <th style="width:120px; white-space:nowrap;">카테고리</th>
                    <th>구경한 프로젝트 제목</th>
                    <th style="width:150px; white-space:nowrap;">메이커</th>
                </tr>
            </thead>
            <tbody>
                <% if (viewLogs.isEmpty()) { %>
                    <tr>
                        <td colspan="6" style="text-align:center; padding:40px; color:#868e96;">
                            아직 기록된 상품 조회 로그가 없습니다. 상세 페이지를 클릭해 구경하면 이곳에 실시간으로 기록됩니다!
                        </td>
                    </tr>
                <% } else { 
                    for (String[] v : viewLogs) { %>
                    <tr class="searchable-row">
                        <td style="color:#868e96; font-weight:700; white-space:nowrap;">#<%= v[0] %></td>
                        <td style="font-size:12.5px; color:#495057; white-space:nowrap;"><%= v[7] %></td>
                        <td style="white-space:nowrap;">
                            <strong style="color:#1971c2;"><%= v[2] %></strong>
                            <span style="font-size:12px; color:#868e96;">(<%= v[1] %>)</span>
                        </td>
                        <td style="white-space:nowrap; font-weight:600; color:#495057;"><%= v[5] %></td>
                        <td>
                            <a href="Detail.wa?id=<%= v[3] %>" style="font-weight:700; color:#212529; text-decoration:none;">
                                [#<%= v[3] %>] <%= v[4] %>
                            </a>
                        </td>
                        <td style="white-space:nowrap; color:#495057;"><%= v[6] %></td>
                    </tr>
                <%  }
                   } %>
            </tbody>
        </table>
    </div>

    <!-- [탭 4] 전체 메이커 1:1 문의 및 만족도 리뷰 로그 -->
    <div class="mypage-tab-content" id="adm-tab-inquiries">
        <table class="admin-table" id="table-inquiries">
            <thead>
                <tr>
                    <th style="width:95px; white-space:nowrap;">유형</th>
                    <th style="width:150px; white-space:nowrap;">작성 일시</th>
                    <th style="width:150px; white-space:nowrap;">작성자 (ID)</th>
                    <th style="width:260px;">대상 프로젝트</th>
                    <th>문의 / 리뷰 내용</th>
                    <th class="no-export" style="width:85px; white-space:nowrap; text-align:center;">관리</th>
                </tr>
            </thead>
            <tbody>
                <% if (commentLogs.isEmpty()) { %>
                    <tr><td colspan="6" style="text-align:center; padding:40px; color:#868e96;">등록된 문의나 리뷰가 없습니다.</td></tr>
                <% } else { 
                    for (String[] c : commentLogs) { 
                        boolean isInq = c[6] != null && c[6].startsWith("[문의");
                        int stars = Integer.parseInt(c[5]);
                %>
                    <tr class="searchable-row">
                        <td style="white-space:nowrap;">
                            <% if (isInq) { %>
                                <span class="badge PENDING" style="background:#e7f5ff; color:#1971c2;">1:1 문의</span>
                            <% } else { %>
                                <span class="badge APPROVED">리뷰(<%= stars %>점)</span>
                            <% } %>
                        </td>
                        <td style="font-size:12.5px; color:#868e96; white-space:nowrap;"><%= c[7] %></td>
                        <td style="white-space:nowrap;">
                            <strong><%= c[4] %></strong>
                            <span style="font-size:12px; color:#868e96;">(<%= c[3] %>)</span>
                        </td>
                        <td>
                            <a href="Detail.wa?id=<%= c[1] %>#community" style="font-weight:700; color:#212529; text-decoration:none; font-size:13px;">
                                <%= c[2] %>
                            </a>
                        </td>
                        <td style="font-size:13.5px; color:#212529; line-height:1.45;"><%= c[6] %></td>
                        <td class="no-export" style="text-align:center; white-space:nowrap;">
                            <form action="Admin.wa" method="post" onsubmit="return confirm('이 글을 관리자 권한으로 삭제하시겠습니까?');">
                                <input type="hidden" name="mode" value="deleteComment">
                                <input type="hidden" name="comment_id" value="<%= c[0] %>">
                                <button type="submit" class="btn-act btn-del">삭제</button>
                            </form>
                        </td>
                    </tr>
                <%  }
                   } %>
            </tbody>
        </table>
    </div>

</div>

<%@ include file="wadiz_footer.jsp" %>

<script>
let currentActiveAdminTab = '<%= initialTab %>';

window.addEventListener('DOMContentLoaded', () => {
    switchAdminTab('<%= initialTab %>');
    initAdminCharts();
});

function switchAdminTab(tabName) {
    currentActiveAdminTab = tabName;
    document.querySelectorAll('.mypage-tab-btn').forEach(btn => btn.classList.remove('active'));
    document.querySelectorAll('.mypage-tab-content').forEach(box => box.classList.remove('active'));

    const targetBtn = document.getElementById('adm-btn-' + tabName);
    const targetBox = document.getElementById('adm-tab-' + tabName);
    if (targetBtn && targetBox) {
        targetBtn.classList.add('active');
        targetBox.classList.add('active');
    }
}

function filterAdminTables() {
    const keyword = document.getElementById('adminLogSearchInput').value.trim().toLowerCase();
    document.querySelectorAll('.searchable-row').forEach(row => {
        const text = row.textContent.toLowerCase();
        row.style.display = text.includes(keyword) ? '' : 'none';
    });
}

// [핵심] 현재 활성화된 탭의 테이블 데이터를 한글 깨짐 없는 UTF-8 BOM 엑셀(CSV) 파일로 즉시 다운로드
function exportActiveTabToCsv() {
    const table = document.getElementById('table-' + currentActiveAdminTab);
    if (!table) return;

    let csvRows = [];
    const rows = table.querySelectorAll('tr');

    rows.forEach(row => {
        if (row.style.display === 'none') return; // 검색 필터로 숨겨진 행은 제외하고 다운로드
        let cols = row.querySelectorAll('th:not(.no-export), td:not(.no-export)');
        let rowData = [];
        cols.forEach(col => {
            let text = col.innerText.replace(/(\r\n|\n|\r)/gm, ' ').replace(/\s+/g, ' ').trim();
            text = text.replace(/"/g, '""');
            rowData.push('"' + text + '"');
        });
        if (rowData.length > 0) {
            csvRows.push(rowData.join(','));
        }
    });

    // UTF-8 BOM(\uFEFF)을 앞에 붙여 MS 엑셀에서 열어도 한글이 100% 깨지지 않도록 처리
    const csvString = '\uFEFF' + csvRows.join('\n');
    const blob = new Blob([csvString], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);

    const link = document.createElement('a');
    const today = new Date().toISOString().slice(0, 10);
    link.href = url;
    link.download = 'SML_ADMIN_' + currentActiveAdminTab.toUpperCase() + '_' + today + '.csv';
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
}

function initAdminCharts() {
    const ctxDoughnut = document.getElementById('categoryDoughnutChart');
    if (ctxDoughnut) {
        new Chart(ctxDoughnut, {
            type: 'doughnut',
            data: {
                labels: [<%= catLabelsJs.toString() %>],
                datasets: [{
                    data: [<%= catDataJs.toString() %>],
                    backgroundColor: [
                        '#00c4c4', '#339af0', '#fcc419', '#51cf66', 
                        '#ff6b6b', '#845ef7', '#fd7e14', '#20c997'
                    ],
                    borderWidth: 2,
                    borderColor: '#ffffff'
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                plugins: {
                    legend: {
                        position: 'right',
                        labels: { font: { family: 'Pretendard', size: 12, weight: 'bold' } }
                    }
                }
            }
        });
    }

    const ctxBar = document.getElementById('paymentMethodBarChart');
    if (ctxBar) {
        new Chart(ctxBar, {
            type: 'bar',
            data: {
                labels: ['신용/체크카드', '카카오페이', '네이버페이', '취소/환불'],
                datasets: [{
                    label: '주문 건수 (건)',
                    data: [<%= cardOrderCnt %>, <%= kakaoOrderCnt %>, <%= naverOrderCnt %>, <%= canceledOrderCnt %>],
                    backgroundColor: ['#00c4c4', '#FEE500', '#03C75A', '#ff8787'],
                    borderRadius: 8,
                    barThickness: 38
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                plugins: {
                    legend: { display: false }
                },
                scales: {
                    y: {
                        beginAtZero: true,
                        ticks: { stepSize: 1 }
                    }
                }
            }
        });
    }
}
</script>
</body>
</html>