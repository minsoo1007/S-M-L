<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.text.NumberFormat, wadiz.product.dto.ProductDTO" %>
<%
    ProductDTO p = (ProductDTO) request.getAttribute("project");
    if (p == null) { response.sendRedirect("MyPage.wa?tab=projects"); return; }

    List<String[]> customers = (List<String[]>) request.getAttribute("customers");
    List<String[]> quantities = (List<String[]>) request.getAttribute("quantities");
    List<String[]> boardList = (List<String[]>) request.getAttribute("boardList");
    String[] metaInfo = (String[]) request.getAttribute("metaInfo");
    List<String> viewLogs = (List<String>) request.getAttribute("viewLogs");
    String customStory = (String) request.getAttribute("customStory");
    List<String[]> newsList = (List<String[]>) request.getAttribute("newsList");

    int viewCount = (Integer) request.getAttribute("viewCount");
    long grossFunding = (Long) request.getAttribute("grossFunding");
    long platformFee = (Long) request.getAttribute("platformFee");
    long sellerPayout = (Long) request.getAttribute("sellerPayout");
    long projectedGross = (Long) request.getAttribute("projectedGross");
    long projectedNet = (Long) request.getAttribute("projectedNet");
    int totalProdQty = (Integer) request.getAttribute("totalProdQty");
    int validOrderCount = (Integer) request.getAttribute("validOrderCount");
    double conversionRate = (Double) request.getAttribute("conversionRate");

    NumberFormat nf = NumberFormat.getInstance();
    String msg = request.getParameter("msg");
    String initTab = request.getParameter("tab") != null ? request.getParameter("tab") : "funding";
    String st = p.getStatus() != null ? p.getStatus() : "APPROVED";
%>
<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>S-M-L 판매자 관제 센터 - <%= p.getTitle() %></title>
    <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css" />
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/maker_manage.css?v=1">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/maker_payments.css?v=1">
    <script src="<%= request.getContextPath() %>/js/wadiz_order_images.js?v=1"></script>
</head>
<body class="wadiz-maker-manage-page" data-project-id="<%= p.getId() %>" data-initial-tab="<%= wadiz.order.payment.FundingWeb.html(initTab) %>">

<header class="mk-topbar">
    <a href="MakerManage.wa?id=<%= p.getId() %>" class="mk-brand">
        <i class="fa-solid fa-chart-line mk-manage-icon-mint"></i>
        S-M-L 판매자 관제 센터
        <span class="mk-brand-badge">3대 분류 · 7개 메뉴</span>
    </a>
    <div class="mk-top-links">
        <a href="Detail.wa?id=<%= p.getId() %>"><i class="fa-solid fa-eye"></i> 내 상품 보기</a>
        <a href="MyPage.wa?tab=projects"><i class="fa-solid fa-folder-open"></i> 내 프로젝트 목록</a>
        <a href="Main.wa"><i class="fa-solid fa-store"></i> 메인 스토어</a>
    </div>
</header>

<div class="mk-shell">
    <aside class="mk-sidebar">
        <div class="mk-nav-group">1. 업무</div>
        <button type="button" class="mk-nav-btn" id="nav-funding" data-maker-tab="funding">
            <span><i class="fa-solid fa-rocket mk-manage-nav-icon"></i> 프로젝트 펀딩 현황</span>
            <span class="mk-nav-badge">D-<%= Math.max(0, p.getRemainingDay()) %></span>
        </button>
        <button type="button" class="mk-nav-btn" id="nav-payments" data-maker-tab="payments">
            <span><i class="fa-solid fa-credit-card mk-manage-nav-icon"></i> 결제 / 환불</span>
        </button>
        <button type="button" class="mk-nav-btn" id="nav-update" data-maker-tab="update">
            <span><i class="fa-solid fa-wand-magic-sparkles mk-manage-nav-icon"></i> 상품 정보 업데이트</span>
            <span class="mk-nav-badge">즉시반영</span>
        </button>

        <div class="mk-nav-group">2. 관리</div>
        <button type="button" class="mk-nav-btn" id="nav-customers" data-maker-tab="customers">
            <span><i class="fa-solid fa-users mk-manage-nav-icon"></i> 고객 정보 관리</span>
            <span class="mk-nav-badge"><%= customers != null ? customers.size() : 0 %></span>
        </button>
        <button type="button" class="mk-nav-btn" id="nav-board" data-maker-tab="board">
            <span><i class="fa-solid fa-comments mk-manage-nav-icon"></i> 문의 및 상품 리뷰 관리</span>
            <span class="mk-nav-badge"><%= boardList != null ? boardList.size() : 0 %></span>
        </button>

        <div class="mk-nav-group">3. 분석 · 승인</div>
        <button type="button" class="mk-nav-btn" id="nav-approval" data-maker-tab="approval">
            <span><i class="fa-solid fa-file-signature mk-manage-nav-icon"></i> 관리자 승인 (수정·취소)</span>
            <span class="mk-nav-badge"><%= st %></span>
        </button>
        <button type="button" class="mk-nav-btn" id="nav-logs" data-maker-tab="logs">
            <span><i class="fa-solid fa-server mk-manage-nav-icon"></i> 열람 횟수 및 로그 기록</span>
            <span class="mk-nav-badge"><%= viewCount %>회</span>
        </button>
    </aside>

    <main class="mk-main">
        <% if ("imgSaved".equals(msg)) { %><div class="mk-alert">🖼️ 대표 이미지가 즉시 변경되었습니다.</div><% } %>
        <% if ("storySaved".equals(msg)) { %><div class="mk-alert">📖 상세 페이지 스토리가 즉시 저장되었습니다.</div><% } %>
        <% if ("newsAdded".equals(msg)) { %><div class="mk-alert">📣 새소식이 상세 페이지에 등록되었습니다.</div><% } %>
        <% if ("newsDeleted".equals(msg)) { %><div class="mk-alert">🗑️ 선택한 새소식이 삭제되었습니다.</div><% } %>
        <% if ("editReq".equals(msg)) { %><div class="mk-alert">✏️ 관리자에게 프로젝트 수정 신청이 접수되었습니다.</div><% } %>
        <% if ("cancelReq".equals(msg)) { %><div class="mk-alert">🚫 관리자에게 프로젝트 취소 신청이 접수되었습니다.</div><% } %>
        <% if ("replyDone".equals(msg)) { %><div class="mk-alert">💬 메이커 답변이 정상 등록되었습니다.</div><% } %>
        <% if ("shipSaved".equals(msg)) { %><div class="mk-alert">🚚 고객 주문의 진행/배송 상태가 변경되었습니다.</div><% } %>

        <!-- 상단 프로젝트 관제 배너 -->
        <div class="mk-banner">
            <img src="<%= p.getThumbnailUrl() %>" alt="썸네일" data-fallback-src="https://placehold.co/200x150/1e293b/94a3b8?text=S-M-L">
            <div class="mk-manage-banner-info">
                <div class="mk-manage-banner-label">
                    프로젝트 #<%= p.getId() %> · <%= p.getCategory() %> · 상태: <%= st %>
                </div>
                <h2 class="mk-manage-banner-title"><%= p.getTitle() %></h2>
                <div class="mk-manage-banner-meta">
                    목표 금액 <%= nf.format(p.getTargetAmount()) %>원 · 현재 달성률 <strong class="mk-manage-banner-rate"><%= nf.format(p.getAchievementRate()) %>%</strong> · 마감까지 <strong>D-<%= Math.max(0, p.getRemainingDay()) %>일</strong>
                </div>
            </div>
        </div>

        <% if (request.getAttribute("paymentRows") != null) { %>
        <section class="mk-pane" id="pane-payments">
            <jsp:include page="maker_payments.jsp" />
        </section>
        <% } %>
        <!-- [탭 1] 프로젝트 펀딩 현황 (펀딩 현황 + 매출·순수익·예상수익 통합) -->
        <section class="mk-pane" id="pane-funding">
            <div class="mk-sec-title"><i class="fa-solid fa-rocket mk-manage-icon-mint"></i> 프로젝트 펀딩 및 수익 현황</div>

            <!-- 1줄: 펀딩 현황 KPI -->
            <div class="mk-kpi-grid">
                <div class="mk-kpi-card">
                    <div class="mk-kpi-label">현재 달성률</div>
                    <div class="mk-kpi-val mk-manage-value-mint"><%= nf.format(p.getAchievementRate()) %>%</div>
                    <div class="mk-kpi-sub">목표 <%= nf.format(p.getTargetAmount()) %>원</div>
                </div>
                <div class="mk-kpi-card">
                    <div class="mk-kpi-label">총 매출액 (100%)</div>
                    <div class="mk-kpi-val"><%= nf.format(grossFunding) %>원</div>
                    <div class="mk-kpi-sub">유효 주문 <%= validOrderCount %>건</div>
                </div>
                <div class="mk-kpi-card">
                    <div class="mk-kpi-label">제작 필요 총 수량</div>
                    <div class="mk-kpi-val mk-manage-value-blue"><%= totalProdQty %>개</div>
                    <div class="mk-kpi-sub">취소/실패 건 제외</div>
                </div>
                <div class="mk-kpi-card">
                    <div class="mk-kpi-label">마감 잔여일</div>
                    <div class="mk-kpi-val mk-manage-value-red">D-<%= Math.max(0, p.getRemainingDay()) %></div>
                    <div class="mk-kpi-sub">심사 상태: <%= st %></div>
                </div>
            </div>

            <!-- 2줄: 수익 정산 KPI (20% / 80% / 종료일 예상) -->
            <div class="mk-kpi-grid mk-manage-kpi-three">
                <div class="mk-kpi-card">
                    <div class="mk-kpi-label">플랫폼 수수료 (20%)</div>
                    <div class="mk-kpi-val mk-manage-value-red">-<%= nf.format(platformFee) %>원</div>
                    <div class="mk-kpi-sub">관리자 플랫폼 정산분</div>
                </div>
                <div class="mk-kpi-card mk-manage-kpi-mint-card">
                    <div class="mk-kpi-label mk-manage-value-green">현재 순수익 (판매자 80%)</div>
                    <div class="mk-kpi-val mk-manage-value-green"><%= nf.format(sellerPayout) %>원</div>
                    <div class="mk-kpi-sub">수수료 차감 후 실수령액</div>
                </div>
                <div class="mk-kpi-card mk-manage-kpi-blue-card">
                    <div class="mk-kpi-label mk-manage-value-dark-blue">펀딩 종료일 예상 순수익 (80%)</div>
                    <div class="mk-kpi-val mk-manage-value-dark-blue"><%= nf.format(projectedNet) %>원</div>
                    <div class="mk-kpi-sub">예상 총매출 <%= nf.format(projectedGross) %>원 기준</div>
                </div>
            </div>

            <div class="mk-card">
                <h3>📦 리워드 옵션별 제작 필요 수량 집계</h3>
                <% if (quantities == null || quantities.isEmpty()) { %>
                    <p class="mk-manage-empty-message">아직 결제 완료된 제작 수량이 없습니다.</p>
                <% } else { %>
                    <table class="mk-table">
                        <tr><th>리워드 옵션명</th><th>주문 건수</th><th>제작 필요 수량</th><th>옵션 매출액</th></tr>
                        <% for (String[] q : quantities) { %>
                            <tr>
                                <td><strong><%= q[0] %></strong></td>
                                <td><%= q[2] %>건</td>
                                <td><strong class="mk-manage-amount-mint"><%= q[1] %>개</strong></td>
                                <td><%= nf.format(Long.parseLong(q[3])) %>원</td>
                            </tr>
                        <% } %>
                    </table>
                <% } %>
            </div>

            <div class="mk-card">
                <h3>📊 정산 구조 요약 (플랫폼 20% / 판매자 80%)</h3>
                <table class="mk-table">
                    <tr><th>항목</th><th>비율</th><th>현재 확정 금액</th><th>종료일 예상 금액 (D-<%= Math.max(0, p.getRemainingDay()) %> 반영)</th></tr>
                    <tr><td>전체 펀딩 매출</td><td>100%</td><td><strong><%= nf.format(grossFunding) %>원</strong></td><td><%= nf.format(projectedGross) %>원</td></tr>
                    <tr><td>플랫폼 운영 수수료</td><td>20%</td><td class="mk-manage-value-red">-<%= nf.format(platformFee) %>원</td><td class="mk-manage-value-red">-<%= nf.format(projectedGross - projectedNet) %>원</td></tr>
                    <tr class="mk-manage-summary-row"><td><strong>판매자 최종 정산액</strong></td><td><strong>80%</strong></td><td><strong class="mk-manage-value-green"><%= nf.format(sellerPayout) %>원</strong></td><td><strong class="mk-manage-value-dark-blue"><%= nf.format(projectedNet) %>원</strong></td></tr>
                </table>
            </div>
        </section>

        <!-- [탭 2] 상품 정보 업데이트 (관리자 승인 없이 즉시 반영) -->
        <section class="mk-pane" id="pane-update">
            <div class="mk-sec-title"><i class="fa-solid fa-wand-magic-sparkles mk-manage-value-green"></i> 상품 정보 업데이트 (내용 즉시 변경)</div>

            <div class="mk-card">
                <h3>🖼️ 대표 이미지 즉시 변경</h3>
                <form action="MakerManage.wa?id=<%= p.getId() %>" method="post" class="mk-manage-thumbnail-form">
                    <input type="hidden" name="mode" value="updateImage">
                    <div class="mk-manage-thumbnail-field">
                        <label class="mk-label">새 이미지 URL</label>
                        <input type="text" name="thumbnail_url" class="mk-input mk-manage-thumbnail-input" value="<%= p.getThumbnailUrl() %>" required>
                    </div>
                    <button type="submit" class="mk-btn-dark mk-manage-thumbnail-submit">이미지 즉시 변경</button>
                </form>
            </div>

            <div class="mk-manage-update-grid">
                <div class="mk-card mk-manage-flush-card">
                    <h3>📖 상세 페이지 스토리 본문 수정</h3>
                    <form action="MakerManage.wa?id=<%= p.getId() %>" method="post">
                        <input type="hidden" name="mode" value="saveStory">
                        <label class="mk-label">스토리 본문 내용 (상세 페이지 [스토리] 탭에 즉시 반영)</label>
                        <textarea name="story_content" class="mk-textarea" rows="8" placeholder="서포터들에게 전하고 싶은 프로젝트 스토리를 자유롭게 작성하세요." required><%= customStory != null ? customStory : "" %></textarea>
                        <button type="submit" class="mk-btn-primary">📖 스토리 즉시 저장하기</button>
                    </form>
                </div>

                <div class="mk-card mk-manage-flush-card">
                    <h3>📣 상세 페이지 새소식 등록 · 관리 (<%= newsList != null ? newsList.size() : 0 %>건)</h3>
                    <form action="MakerManage.wa?id=<%= p.getId() %>" method="post" class="mk-manage-news-form">
                        <input type="hidden" name="mode" value="addNews">
                        <div class="mk-manage-news-fields">
                            <select name="news_category" class="mk-input mk-manage-news-category">
                                <option value="🎁 이벤트">🎁 이벤트</option>
                                <option value="🏭 생산공지">🏭 생산공지</option>
                                <option value="📢 안내사항">📢 안내사항</option>
                            </select>
                            <input type="text" name="news_title" class="mk-input mk-manage-news-title" placeholder="새소식 제목 입력" required>
                        </div>
                        <textarea name="news_content" class="mk-textarea" rows="3" placeholder="새소식 본문 내용을 입력하세요." required></textarea>
                        <button type="submit" class="mk-btn-dark">📣 새소식 즉시 등록하기</button>
                    </form>

                    <% if (newsList != null && !newsList.isEmpty()) {
                        for (String[] n : newsList) { %>
                        <div class="mk-manage-news-row">
                            <div>
                                <span class="mk-manage-news-label">[<%= n[1] %>]</span>
                                <strong><%= n[2] %></strong>
                                <span class="mk-manage-news-date"><%= n[4] %></span>
                            </div>
                            <form action="MakerManage.wa?id=<%= p.getId() %>" method="post" data-maker-confirm="이 새소식을 삭제할까요?">
                                <input type="hidden" name="mode" value="deleteNews">
                                <input type="hidden" name="news_id" value="<%= n[0] %>">
                                <button type="submit" class="mk-manage-news-delete">삭제</button>
                            </form>
                        </div>
                    <%  }
                       } %>
                </div>
            </div>
        </section>

        <!-- [탭 3] 고객 정보 관리 (펀딩 중 / 배송중 / 배송완료 3단계 상태 관리) -->
        <section class="mk-pane" id="pane-customers">
            <div class="mk-sec-title"><i class="fa-solid fa-users mk-manage-icon-blue"></i> 고객 정보 및 배송지 관리</div>
            <div class="mk-card">
                <div class="mk-manage-customers-heading">
                    <h3 class="mk-manage-section-heading">👥 펀딩 결제 고객 목록 (<span id="custVisibleCnt"><%= customers != null ? customers.size() : 0 %></span>건)</h3>
                    <div class="mk-manage-customer-controls">
                        <select id="custStatusFilter" data-maker-filter="change" class="mk-manage-customer-filter">
                            <option value="ALL">전체 상태</option>
                            <option value="FUNDING">펀딩 중</option>
                            <option value="SHIPPING">배송중</option>
                            <option value="DELIVERED">배송완료</option>
                            <option value="CANCELED">취소됨</option>
                        </select>
                        <input type="text" id="custSearchInput" data-maker-filter="input" placeholder="이름, 전화번호, 주소, 옵션 검색..."
                               class="mk-manage-customer-search">
                        <button type="button" data-maker-manage-action="export"
                                class="mk-manage-customer-export">
                            <i class="fa-solid fa-file-excel"></i> 배송목록 CSV 저장
                        </button>
                    </div>
                </div>
                <% if (customers == null || customers.isEmpty()) { %>
                    <p class="mk-manage-empty-message">아직 펀딩에 참여한 고객이 없습니다.</p>
                <% } else { %>
                    <div class="mk-manage-table-scroll">
                        <table class="mk-table" id="customerTable">
                            <thead>
                                <tr>
                                    <th>주문번호</th><th>고객명</th><th>아이디</th><th>전화번호</th>
                                    <th>배송지 주소</th><th>배송 메모</th><th>선택 옵션</th><th>수량</th><th>결제액</th><th>상태</th>
                                </tr>
                            </thead>
                            <tbody>
                            <% for (String[] c : customers) {
                                boolean isCan = "CANCEL".equalsIgnoreCase(c[9]) || "CANCELED".equalsIgnoreCase(c[9]);
                                String shipSt = (c.length > 11 && c[11] != null) ? c[11] : "FUNDING";
                                String rowStatus = isCan ? "CANCELED" : shipSt;

                                String rawAddr = c[7] != null ? c[7] : "-";
                                String pureAddr = rawAddr;
                                String deliveryMemo = "-";
                                int memoIdx = rawAddr.indexOf("[배송메모:");
                                if (memoIdx != -1) {
                                    pureAddr = rawAddr.substring(0, memoIdx).trim();
                                    int endIdx = rawAddr.indexOf("]", memoIdx);
                                    deliveryMemo = (endIdx != -1) ? rawAddr.substring(memoIdx + 6, endIdx).trim() : rawAddr.substring(memoIdx + 6).trim();
                                    if (deliveryMemo.isEmpty()) deliveryMemo = "-";
                                }

                                String addrMain = pureAddr;
                                String addrZip = "";
                                if (pureAddr.startsWith("(") && pureAddr.indexOf(")") > 0) {
                                    int closeZip = pureAddr.indexOf(")");
                                    addrZip = pureAddr.substring(0, closeZip + 1).trim();
                                    addrMain = pureAddr.substring(closeZip + 1).trim();
                                }

                                String rawOpt = c[2] != null ? c[2] : "-";
                                String optMain = rawOpt;
                                String optSub = "";
                                int optParen = rawOpt.lastIndexOf("(");
                                if (optParen > 0 && rawOpt.endsWith(")")) {
                                    optMain = rawOpt.substring(0, optParen).trim();
                                    optSub = rawOpt.substring(optParen).trim();
                                }
                            %>
                                <tr class="cust-row <%= isCan ? "mk-manage-customer-canceled" : "" %>" data-status="<%= rowStatus %>">
                                    <td class="mk-manage-nowrap">#<%= c[0] %></td>
                                    <td class="mk-manage-nowrap"><strong><%= c[5] %></strong></td>
                                    <td class="mk-manage-muted-nowrap"><%= c[1] %></td>
                                    <td class="mk-manage-nowrap"><%= c[6] %></td>
                                    <td class="mk-manage-address-cell">
                                        <div><%= addrMain %></div>
                                        <div class="mk-manage-address-detail">
                                            <% if (!addrZip.isEmpty()) { %>
                                                <span class="mk-manage-address-zip"><%= addrZip %></span>
                                            <% } %>
                                            <button type="button" data-maker-manage-action="copy-address" data-copy-address="<%= wadiz.order.payment.FundingWeb.html(pureAddr) %>" title="주소 복사"
                                                    class="mk-manage-address-copy">복사</button>
                                        </div>
                                    </td>
                                    <td class="mk-manage-memo-cell"><%= deliveryMemo %></td>
                                    <td class="mk-manage-option-cell">
                                        <div><%= optMain %></div>
                                        <% if (!optSub.isEmpty()) { %>
                                            <div class="mk-manage-reward-label"><%= optSub %></div>
                                        <% } %>
                                    </td>
                                    <td class="mk-manage-centered-nowrap"><strong class="mk-manage-value-mint"><%= c[3] %>개</strong></td>
                                    <td class="mk-manage-nowrap"><%= nf.format(Long.parseLong(c[4])) %>원</td>
                                    <td class="mk-manage-nowrap">
                                        <% if (isCan) { %>
                                            <strong class="mk-manage-value-muted">취소됨</strong>
                                        <% } else { %>
                                            <form action="MakerManage.wa?id=<%= p.getId() %>" method="post" class="mk-manage-flush-form">
                                                <input type="hidden" name="mode" value="updateShipStatus">
                                                <input type="hidden" name="order_id" value="<%= c[0] %>">
                                                <select name="ship_status" class="ship-select <%= shipSt %>" data-maker-manage-action="ship-submit">
                                                    <option value="FUNDING" <%= "FUNDING".equals(shipSt) ? "selected" : "" %>>펀딩 중</option>
                                                    <option value="SHIPPING" <%= "SHIPPING".equals(shipSt) ? "selected" : "" %>>배송중</option>
                                                    <option value="DELIVERED" <%= "DELIVERED".equals(shipSt) ? "selected" : "" %>>배송완료</option>
                                                </select>
                                            </form>
                                        <% } %>
                                    </td>
                                </tr>
                            <% } %>
                            </tbody>
                        </table>
                    </div>
                <% } %>
            </div>
        </section>

        <!-- [탭 4] 문의 및 상품 리뷰 관리 -->
        <section class="mk-pane" id="pane-board">
            <div class="mk-sec-title"><i class="fa-solid fa-comments mk-manage-icon-amber"></i> 1:1 문의 및 내 상품 리뷰 관리</div>
            <div class="mk-card">
                <h3>💬 서포터 문의 · 리뷰 통합 관리 (<%= boardList != null ? boardList.size() : 0 %>건)</h3>
                <% if (boardList == null || boardList.isEmpty()) { %>
                    <p class="mk-manage-empty-message">등록된 문의나 리뷰가 없습니다.</p>
                <% } else {
                    for (String[] b : boardList) {
                        boolean isReply = b[3] != null && b[3].startsWith("[메이커 답변]");
                        boolean isInq = b[3] != null && b[3].startsWith("[문의");
                %>
                    <div class="mk-manage-question-row <%= isReply ? "mk-manage-question-row-replied" : "" %>">
                        <div class="mk-manage-question-heading">
                            <div>
                                <span class="mk-manage-question-badge <%= isReply ? "mk-manage-question-badge-replied" : (isInq ? "mk-manage-question-badge-inquiry" : "mk-manage-question-badge-pending") %>">
                                    <%= isReply ? "메이커 답변" : (isInq ? "1:1 문의" : "★ " + b[5] + "점 리뷰") %>
                                </span>
                                <strong><%= b[1] %> (<%= b[2] %>)</strong>
                            </div>
                            <span class="mk-manage-question-date"><%= b[4] %></span>
                        </div>
                        <div class="mk-manage-question-text"><%= b[3] %></div>
                        <% if (!isReply) { %>
                            <form action="MakerManage.wa?id=<%= p.getId() %>" method="post" class="mk-manage-reply-form">
                                <input type="hidden" name="mode" value="replyInquiry">
                                <input type="hidden" name="parent_id" value="<%= b[0] %>">
                                <input type="hidden" name="target_user" value="<%= b[1] %>">
                                <input type="text" name="reply_text" class="mk-input mk-manage-reply-input" placeholder="<%= b[1] %>님에게 메이커 답변을 남겨보세요" required>
                                <button type="submit" class="mk-manage-reply-button">답변 등록</button>
                            </form>
                        <% } %>
                    </div>
                <%  }
                   } %>
            </div>
        </section>

        <!-- [탭 5] 관리자 승인 (수정 · 취소 신청) -->
        <section class="mk-pane" id="pane-approval">
            <div class="mk-sec-title"><i class="fa-solid fa-file-signature mk-manage-icon-purple"></i> 관리자 승인 요청 (수정 · 취소)</div>

            <div class="mk-card mk-manage-approval-info">
                <h3>📌 현재 심사 / 승인 상태 기록</h3>
                <div class="mk-manage-approval-description">
                    <div>• <strong>현재 상태:</strong> <%= st %></div>
                    <div>• <strong>최근 등록/신청 일시:</strong> <%= metaInfo != null ? metaInfo[1] : "-" %></div>
                    <div>• <strong>최근 신청/반려 사유 기록:</strong> <%= metaInfo != null ? metaInfo[0] : "-" %></div>
                </div>
            </div>

            <div class="mk-manage-approval-grid">
                <div class="mk-card mk-manage-flush-card">
                    <h3>✏️ 프로젝트 핵심 정보 수정 신청 (관리자 검토 필요)</h3>
                    <form action="MakerManage.wa?id=<%= p.getId() %>" method="post">
                        <input type="hidden" name="mode" value="requestEdit">
                        <label class="mk-label">프로젝트 제목</label>
                        <input type="text" name="edit_title" class="mk-input" value="<%= p.getTitle() %>" required>

                        <label class="mk-label">핵심 설명 (Core Message)</label>
                        <textarea name="edit_core_message" class="mk-textarea" rows="3" required><%= p.getCoreMessage() != null ? p.getCoreMessage() : "" %></textarea>

                        <input type="hidden" name="edit_thumbnail_url" value="<%= p.getThumbnailUrl() %>">

                        <div class="mk-manage-approval-input-grid">
                            <div>
                                <label class="mk-label">목표 금액 (원)</label>
                                <input type="number" name="edit_target_amount" class="mk-input" value="<%= p.getTargetAmount() %>" min="10000" required>
                            </div>
                            <div>
                                <label class="mk-label">남은 마감일 (일)</label>
                                <input type="number" name="edit_remaining_day" class="mk-input" value="<%= p.getRemainingDay() %>" min="0" required>
                            </div>
                        </div>

                        <label class="mk-label">수정 신청 사유 (관리자 검토용)</label>
                        <input type="text" name="edit_reason" class="mk-input" placeholder="예: 목표 금액 조정 및 마감일 연장 요청" required>

                        <button type="submit" class="mk-btn-primary">관리자에게 수정 신청하기</button>
                    </form>
                </div>

                <div class="mk-card mk-manage-danger-card">
                    <div>
                        <h3 class="mk-manage-value-red">🚫 프로젝트 취소 신청</h3>
                        <p class="mk-manage-danger-description">
                            프로젝트 취소는 관리자 승인 후 최종 반영되며, 기존 서포터 결제 내역은 환불 절차로 이관됩니다.
                        </p>
                        <form action="MakerManage.wa?id=<%= p.getId() %>" method="post" data-maker-confirm="정말 이 프로젝트의 취소를 신청하시겠습니까?">
                            <input type="hidden" name="mode" value="requestCancel">
                            <label class="mk-label">취소 사유 *</label>
                            <textarea name="cancel_reason" class="mk-textarea" rows="4" placeholder="관리자에게 전달할 취소 사유를 구체적으로 입력해 주세요." required></textarea>
                            <button type="submit" class="mk-btn-danger">관리자에게 취소 신청하기</button>
                        </form>
                    </div>
                </div>
            </div>
        </section>

        <!-- [탭 6] 열람 횟수 및 각종 로그 기록 -->
        <section class="mk-pane" id="pane-logs">
            <div class="mk-sec-title"><i class="fa-solid fa-server mk-manage-icon-sky"></i> 내 상품 열람 횟수 및 로그 기록</div>
            <div class="mk-kpi-grid mk-manage-kpi-three">
                <div class="mk-kpi-card">
                    <div class="mk-kpi-label">상세 페이지 누적 열람 횟수</div>
                    <div class="mk-kpi-val mk-manage-value-sky"><%= nf.format(viewCount) %>회</div>
                    <div class="mk-kpi-sub">wadiz_view_log 실시간 집계</div>
                </div>
                <div class="mk-kpi-card">
                    <div class="mk-kpi-label">조회 대비 구매 전환율</div>
                    <div class="mk-kpi-val mk-manage-value-green"><%= conversionRate %>%</div>
                    <div class="mk-kpi-sub">유효 주문 <%= validOrderCount %>건 / 열람 <%= viewCount %>회</div>
                </div>
                <div class="mk-kpi-card">
                    <div class="mk-kpi-label">문의 · 리뷰 활동 로그</div>
                    <div class="mk-kpi-val"><%= boardList != null ? boardList.size() : 0 %>건</div>
                    <div class="mk-kpi-sub">누적 서포터 소통 기록</div>
                </div>
            </div>

            <div class="mk-card">
                <h3>🕒 최근 상품 열람(방문) 타임스탬프 로그 (최신 20건)</h3>
                <% if (viewLogs == null || viewLogs.isEmpty()) { %>
                    <p class="mk-manage-empty-message">아직 기록된 열람 로그가 없습니다. 상세 페이지에 방문하면 자동으로 기록됩니다.</p>
                <% } else { %>
                    <table class="mk-table">
                        <tr><th>No.</th><th>이벤트 유형</th><th>열람 일시</th></tr>
                        <% for (int i = 0; i < viewLogs.size(); i++) { %>
                            <tr>
                                <td><%= i + 1 %></td>
                                <td><span class="mk-manage-server-status">PAGE_VIEW</span> · 상세페이지 열람</td>
                                <td><%= viewLogs.get(i) %></td>
                            </tr>
                        <% } %>
                    </table>
                <% } %>
            </div>
        </section>
    </main>
</div>

<script src="<%= request.getContextPath() %>/js/wadiz_maker_manage.js?v=1"></script>
</body>
</html>