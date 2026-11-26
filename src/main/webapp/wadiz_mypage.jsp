<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.text.NumberFormat, wadiz.product.dto.ProductDTO, wadiz.product.dao.ProductDAO" %>
<%
    request.setCharacterEncoding("UTF-8");

    List<String[]> orders = (List<String[]>) request.getAttribute("orders");
    if (orders == null) {
        response.sendRedirect("MyPage.wa");
        return;
    }

    List<ProductDTO> myProjects = (List<ProductDTO>) request.getAttribute("myProjects");
    Map<Integer, String[]> projectMetaMap = (Map<Integer, String[]>) request.getAttribute("projectMetaMap");
    if (projectMetaMap == null) projectMetaMap = new HashMap<Integer, String[]>();
    if (myProjects == null) myProjects = new ArrayList<ProductDTO>();

    Map<String, String> userDetail = (Map<String, String>) request.getAttribute("userDetail");
    String userName = (String) request.getAttribute("userName");
    String userId = (String) request.getAttribute("userId");

    boolean profileVerified = Boolean.TRUE.equals(request.getAttribute("profileVerified"));
    boolean isSocialUser = Boolean.TRUE.equals(request.getAttribute("isSocialUser"));
    String socialProvider = request.getAttribute("socialProvider") != null ? (String) request.getAttribute("socialProvider") : "";

    String userEmail = (userDetail != null && userDetail.get("email") != null) ? userDetail.get("email") : "";
    String userPhone = (userDetail != null && userDetail.get("phone") != null) ? userDetail.get("phone") : "";
    String userAddr = (userDetail != null && userDetail.get("address") != null) ? userDetail.get("address") : "";

    List<java.util.Map<String, String>> addresses = (List<java.util.Map<String, String>>) request.getAttribute("addresses");
    Map<String,String> primary = addresses.isEmpty() ? Collections.emptyMap() : addresses.get(0);
    String savedDefAddr1 = wadiz.order.payment.FundingWeb.html(primary.get("address"));
    String savedDefAddr2 = wadiz.order.payment.FundingWeb.html(primary.get("detail_address"));
    String savedDefPhone = wadiz.order.payment.FundingWeb.html(userPhone);

    String initialTab = request.getParameter("tab") != null ? request.getParameter("tab") : "orders";
    String updated = request.getParameter("updated");
    String canceled = request.getParameter("canceled");
    String addrSaved = request.getParameter("addrSaved");
    String projMsg = request.getParameter("projMsg");

    NumberFormat nf = NumberFormat.getInstance();
    long totalSpent = 0;
    for (String[] o : orders) {
        String st = (o.length > 10 && o[10] != null) ? o[10].trim().toUpperCase() : "SUCCESS";
        String rfSt = (o.length > 17 && o[17] != null) ? o[17].trim().toUpperCase() : "";
        String fundSt = (o.length > 20 && o[20] != null) ? o[20].trim().toUpperCase() : "OPEN";
        String projSt = (o.length > 21 && o[21] != null) ? o[21].trim().toUpperCase() : "APPROVED";
        long rfAmt = 0L;
        if (o.length > 19 && o[19] != null && !o[19].trim().isEmpty()) {
            try { rfAmt = Long.parseLong(o[19].trim()); } catch (Exception ignore) {}
        }
        boolean isValidPaid = ("SUCCESS".equals(st) || "PAID".equals(st))
                           && !"COMPLETED".equals(rfSt) && !"REFUNDED".equals(rfSt)
                           && !"CANCELED".equals(projSt) && !"FAILED".equals(fundSt);
        if (isValidPaid) {
            long netAmt = Long.parseLong(o[3]) - rfAmt;
            if (netAmt > 0) totalSpent += netAmt;
        }
    }

    String memberGrade = "🌱 프렌즈 서포터";
    String gradeColor = "#0ca678";
    if (totalSpent >= 300000) {
        memberGrade = "💎 VIP 서포터";
        gradeColor = "#7950f2";
    } else if (totalSpent >= 100000) {
        memberGrade = "🥇 골드 서포터";
        gradeColor = "#f59f00";
    } else if (totalSpent >= 30000) {
        memberGrade = "🥈 실버 서포터";
        gradeColor = "#1971c2";
    }
%>
<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>마이페이지 - S-M-L</title>
    <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css" />
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/wadiz_style.css?v=19">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/member_mypage.css?v=review1">
    <script src="//t1.daumcdn.net/mapjsapi/bundle/postcode/prod/postcode.v2.js"></script>
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/notify.css?v=1">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/member_mypage.css?v=status1">
</head>
<body>
<header>
    <div class="inner mypage-header-inner">
        <a href="Main.wa" class="logo">S-M-L 마이페이지</a>
        <div class="mypage-header-links">
            <%@ include file="wadiz_notify.jsp" %>
            <a href="Support.wa" class="btn-header">고객센터 🎧</a>
            <a href="Wish.wa" class="btn-header">찜 목록 💖</a>
            <a href="Cart.wa" class="btn-header">장바구니 🛒</a>
            <a href="Maker.wa" class="btn-header">메이커 스튜디오 🛠️</a>
            <a href="Logout.wa" class="mypage-link-logout">로그아웃</a>
            <a href="Main.wa" class="mypage-link-home">← 메인으로</a>
        </div>
    </div>
</header>

<div id="mypageContainer" class="container mypage-container"
     data-initial-tab="<%= initialTab %>"
     data-user-email="<%= userEmail %>"
     data-user-phone="<%= userPhone %>"
     data-saved-def-phone="<%= savedDefPhone %>">

    <% if ("1".equals(updated)) { %>
        <div class="alert-toast">✅ 회원 개인정보가 성공적으로 수정되었습니다!</div>
    <% } %>
    <% if ("1".equals(addrSaved)) { %>
        <div class="alert-toast">🚚 배송지 변경사항이 반영되었습니다.</div>
    <% } %>
    <% if ("1".equals(canceled)) { %>
        <div class="alert-toast">🔄 선택한 펀딩 참여 내역이 정상적으로 취소(환불) 처리되었으며 프로젝트 모금액에서 차감되었습니다.</div>
    <% } %>
    <% if ("cancel".equals(projMsg)) { %>
        <div class="alert-toast">🚫 프로젝트 취소 신청이 접수되었습니다. 관리자 승인 후 취소 처리됩니다.</div>
    <% } else if ("edit".equals(projMsg)) { %>
        <div class="alert-toast">✏️ 프로젝트 수정 권한 신청이 접수되었습니다. 관리자가 승인하면 즉시 수정 버튼이 열립니다.</div>
    <% } else if ("editDone".equals(projMsg)) { %>
        <div class="alert-toast">✅ 프로젝트 내용·금액·종료일이 성공적으로 수정되었으며 변경 기록이 DB에 저장되었습니다!</div>
    <% } else if ("editDenied".equals(projMsg)) { %>
        <div class="alert-toast alert-toast--danger">⚠️ 관리자 수정 권한 승인을 받은 프로젝트만 수정할 수 있습니다.</div>
    <% } else if ("expired".equals(projMsg)) { %>
        <div class="alert-toast alert-toast--danger">⚠️ 진행 기간이 종료되었거나 취소된 프로젝트는 신청할 수 없습니다.</div>
    <% } %>

    <!-- 상단 프로필 요약 배너 -->
    <div class="mypage-profile-banner mypage-profile-banner--wrap">
        <div class="profile-user-box profile-user-box--flex">
            <div class="profile-avatar-lg profile-avatar-lg--fixed">
                <%= userName != null && !userName.isEmpty() ? userName.substring(0, 1) : "S" %>
            </div>
            <div class="profile-user-info">
                <div class="profile-badge-row">
                    <span class="profile-official-tag">S-M-L 공식 서포터 · 메이커</span>
                    <span class="profile-grade-badge" style="background:<%= gradeColor %>;"><%= memberGrade %></span>
                </div>
                <h2 class="profile-user-name"><%= userName %>님 (<%= userId %>)</h2>
                <div class="profile-user-contact">
                    <%= userEmail.isEmpty() ? "이메일 미등록" : userEmail %> · <%= savedDefPhone.isEmpty() ? "연락처 미등록" : savedDefPhone %>
                </div>

                <div class="profile-addr-row">
                    <% if (!savedDefAddr1.isEmpty()) { %>
                        <span class="profile-addr-pill">📍 기본배송지: <%= savedDefAddr1 %> <%= savedDefAddr2 %></span>
                    <% } %>
                </div>
            </div>
        </div>

        <div class="profile-stats-row profile-stats-row--nowrap">
            <div class="profile-stat-box profile-stat-box--btn" onclick="switchMyTab('orders')">
                <span class="num"><%= orders.size() %>건</span>
                <span class="txt">주문·펀딩 내역</span>
            </div>
            <div class="profile-stat-box profile-stat-box--btn profile-stat-box--wide" onclick="switchMyTab('orders')">
                <span class="num"><%= nf.format(totalSpent) %>원</span>
                <span class="txt">누적 유효 결제액</span>
            </div>
            <div class="profile-stat-box profile-stat-box--btn" onclick="switchMyTab('projects')">
                <span class="num"><%= myProjects.size() %>건</span>
                <span class="txt">내가 만든 프로젝트</span>
            </div>
            <div class="profile-stat-box profile-stat-box--btn" onclick="switchMyTab('history')">
                <span class="num" id="watchCountStat">0건</span>
                <span class="txt">나의 시청 기록</span>
            </div>
        </div>
    </div>

    <!-- 5대 기능 탭 네비게이션 -->
    <div class="mypage-tabs">
        <button type="button" class="mypage-tab-btn" id="btn-orders" onclick="switchMyTab('orders')">
            📦 주문 · 펀딩 참여 내역 (<%= orders.size() %>)
        </button>
        <button type="button" class="mypage-tab-btn" id="btn-shipping" onclick="switchMyTab('shipping')">
            📍 기본 배송지 관리
        </button>
        <button type="button" class="mypage-tab-btn" id="btn-projects" onclick="switchMyTab('projects')">
            🛠️ 내가 만든 프로젝트 (<%= myProjects.size() %>)
        </button>
        <button type="button" class="mypage-tab-btn" id="btn-history" onclick="switchMyTab('history')">
            🕒 나의 시청 기록
        </button>
        <button type="button" class="mypage-tab-btn" id="btn-profile" onclick="switchMyTab('profile')">
            ⚙️ 개인정보 · 비밀번호 수정
        </button>
    </div>

    <!-- 탭 1: 주문 · 펀딩 참여 내역 -->
    <div class="mypage-tab-content" id="tab-orders">
        <% if (orders.isEmpty()) { %>
            <div class="panel mypage-empty-panel">
                아직 참여한 주문·펀딩 내역이 없습니다. 상세 페이지에서 마음에 드는 리워드를 펀딩해 보세요!<br><br>
                <a href="Main.wa" class="mypage-empty-link">인기 프로젝트 둘러보기 →</a>
            </div>
        <% } else { %>
            <!-- 상태별 빠른 필터 바 -->
            <div class="order-filter-bar">
                <button type="button" class="order-filter-btn active" data-filter="ALL" onclick="filterOrders('ALL', this)">
                    전체 <span class="filter-cnt">(<%= orders.size() %>)</span>
                </button>
                <button type="button" class="order-filter-btn" data-filter="PAY" onclick="filterOrders('PAY', this)">
                    💳 결제 대기·완료 <span class="filter-cnt"></span>
                </button>
                <button type="button" class="order-filter-btn" data-filter="SHIP" onclick="filterOrders('SHIP', this)">
                    🚚 배송 출발·중·도착 <span class="filter-cnt"></span>
                </button>
                <button type="button" class="order-filter-btn" data-filter="REFUND" onclick="filterOrders('REFUND', this)">
                    🔄 취소·환불 <span class="filter-cnt"></span>
                </button>
            </div>

            <% for (String[] o : orders) {
                long amt = Long.parseLong(o[3]);
                int qty = o.length > 8 ? Integer.parseInt(o[8]) : 1;
                String payMethod = o.length > 9 ? o[9] : "CARD";
                String payStatus = (o.length > 10 && o[10] != null) ? o[10].trim().toUpperCase() : "SUCCESS";
                String rName = (o.length > 11 && !o[11].isEmpty()) ? o[11] : userName;
                String addr = (o.length > 12 && !o[12].isEmpty()) ? o[12] : userAddr;
                boolean reservedV2 = o.length > 13 && Boolean.parseBoolean(o[13]);
                String fundingEndDate = (o.length > 14 && o[14] != null && !o[14].isEmpty()) ? o[14] : "";

                // 확장 컬럼 (OrderDAO 인덱스 15 ~ 22)
                String carrierCode    = (o.length > 15 && o[15] != null) ? o[15].trim() : "";
                String trackingNumber = (o.length > 16 && o[16] != null) ? o[16].trim() : "";
                String refundStatus   = (o.length > 17 && o[17] != null) ? o[17].trim().toUpperCase() : "";
                String rejectReason   = (o.length > 18 && o[18] != null) ? o[18].trim() : "";
                long refundedAmount   = 0L;
                if (o.length > 19 && o[19] != null && !o[19].trim().isEmpty()) {
                    try { refundedAmount = Long.parseLong(o[19].trim()); } catch (Exception ignore) {}
                }
                String fundingState   = (o.length > 20 && o[20] != null) ? o[20].trim().toUpperCase() : "OPEN";
                String projectStatus  = (o.length > 21 && o[21] != null) ? o[21].trim().toUpperCase() : "APPROVED";
                String scheduleStatus = (o.length > 22 && o[22] != null) ? o[22].trim().toUpperCase() : "";

             // 송장 기반 배송 단계 계산 (0: 송장없음, 2: 배송출발, 3: 배송중, 4: 배송도착)
                int deliveryStep = 0;
                if (!trackingNumber.isEmpty()) {
                    deliveryStep = 2;
                    if ("dev.track.dummy".equalsIgnoreCase(carrierCode)) {
                        try {
                            java.time.Instant targetDoneAt = java.time.Instant.parse(trackingNumber);
                            long remainHours = java.time.Duration.between(java.time.Instant.now(), targetDoneAt).toHours();
                            if (remainHours <= 0) {
                                deliveryStep = 4; // 완료 예정 시각 도달/경과 -> 배송 도착
                            } else if (remainHours <= 12) {
                                deliveryStep = 3; // 12시간 이내 남음 -> 배송 중
                            } else {
                                deliveryStep = 2; // 12시간 초과 남음 -> 배송 출발
                            }
                        } catch (Exception ignore) {
                            deliveryStep = 2;
                        }
                    }
                }

                // 대표 상태 결정 (우선순위: 환불 > 취소/프로젝트종료 > 결제실패 > 배송 > 결제대기 > 결제완료)
                String badgeText = "";
                String badgeCss = "badge-mint";
                String subNotice = "";
                boolean isDangerNotice = false;
                String filterGroup = "PAY";
                boolean isDimmedCard = false;
                boolean isRefundRejected = "REJECTED".equals(refundStatus);
                int shipStep = 0; // 1: 결제완료, 2: 배송출발, 3: 배송중, 4: 배송도착

                if ("REFUNDED".equals(payStatus) || "COMPLETED".equals(refundStatus) || refundedAmount > 0) {
                    if (refundedAmount > 0 && refundedAmount < amt) {
                        badgeText = "부분 환불 완료";
                        subNotice = "💰 총 " + nf.format(refundedAmount) + "원이 환불 처리되었습니다.";
                    } else {
                        badgeText = "환불 완료";
                        isDimmedCard = true;
                    }
                    badgeCss = "badge--refunded";
                    filterGroup = "REFUND";
                } else if ("PENDING".equals(refundStatus) || "REQUESTED".equals(refundStatus) || "APPROVED".equals(refundStatus)) {
                    badgeText = "APPROVED".equals(refundStatus) ? "환불 처리 중" : "환불 대기";
                    badgeCss = "badge--refund-wait";
                    filterGroup = "REFUND";
                    subNotice = "APPROVED".equals(refundStatus)
                              ? "⏳ 환불이 승인되어 결제 수단으로 입금 진행 중입니다."
                              : "⏳ 환불 요청이 접수되어 확인 중입니다.";
                } else if ("CANCELED".equals(payStatus)) {
                    badgeText = "신청 취소";
                    badgeCss = "badge--canceled";
                    filterGroup = "REFUND";
                    isDimmedCard = true;
                } else if ("CANCELED".equals(projectStatus) || "FAILED".equals(fundingState)) {
                    badgeText = "CANCELED".equals(projectStatus) ? "프로젝트 취소" : "펀딩 미달성";
                    badgeCss = "badge--canceled";
                    filterGroup = "REFUND";
                    isDimmedCard = true;
                    subNotice = "📌 프로젝트가 취소 또는 미달성 종료되어 결제가 진행되지 않거나 환불 처리됩니다.";
                } else if ("FAIL".equals(payStatus) || "FAILED".equals(payStatus) || "FAILED".equals(scheduleStatus)) {
                    badgeText = "FAILED".equals(scheduleStatus) ? "예약 결제 실패" : "결제 재확인 필요";
                    badgeCss = "REJECTED";
                    filterGroup = "REFUND";
                    isDangerNotice = true;
                    subNotice = "⚠️ 결제 승인에 실패했습니다. 상세 보기에서 결제 상태를 확인해 주세요.";
                } else if (deliveryStep == 4) {
                    badgeText = "배송 도착";
                    badgeCss = "badge--delivered";
                    filterGroup = "SHIP";
                    shipStep = 4;
                } else if (deliveryStep == 3) {
                    badgeText = "배송 중";
                    badgeCss = "badge--shipping";
                    filterGroup = "SHIP";
                    shipStep = 3;
                } else if (deliveryStep == 2) {
                    badgeText = "배송 출발";
                    badgeCss = "badge--shipped";
                    filterGroup = "SHIP";
                    shipStep = 2;
                } else if ("PENDING".equals(payStatus) || "READY".equals(payStatus) || "RESERVED".equals(payStatus)) {
                    badgeText = reservedV2 ? "결제 대기 (예약)" : "결제 대기";
                    badgeCss = "badge--pay-wait";
                    filterGroup = "PAY";
                } else {
                    badgeText = reservedV2 ? wadiz.order.payment.FundingWeb.status(payStatus) : ("결제 완료 (" + payMethod + ")");
                    badgeCss = "badge-mint";
                    filterGroup = "PAY";
                    shipStep = 1;
                }
            %>
            <div class="order-card <%= isDimmedCard ? "order-card--canceled" : "" %>"
                 data-status-group="<%= filterGroup %>"
                 data-order-id="<%= o[0] %>"
                 data-carrier="<%= wadiz.order.payment.FundingWeb.html(carrierCode) %>"
                 data-tracking="<%= wadiz.order.payment.FundingWeb.html(trackingNumber) %>">
                <a href="Detail.wa?id=<%= o[1] %>">
                    <img src="<%= o[7] %>" alt="썸네일" onerror="this.src='https://placehold.co/200x150/f1f3f5/adb5bd?text=S-M-L';">
                </a>
                <div class="order-card-body">
                    <div class="order-card-meta">
                        <span class="badge <%= badgeCss %>"><%= badgeText %></span>
                        <% if (isRefundRejected) { %>
                            <span class="badge badge--sub-reject">환불 반려</span>
                        <% } %>
                        <span class="order-card-no">주문번호 #<%= o[0] %> · <%= o[4] %></span>
                        <% if (!fundingEndDate.isEmpty()) { %>
                            <span class="order-card-enddate">
							    · 📅 펀딩 종료: <strong><%= fundingEndDate %></strong>
							</span>
                        <% } %>
                    </div>
                    <h4 class="order-card-title">
                        <a href="Detail.wa?id=<%= o[1] %>"><%= o[5] %></a>
                    </h4>
                    <div class="order-card-option">
                        선택 리워드: <strong><%= o[2] %></strong> (수량 <%= qty %>개)
                    </div>
                    <div class="order-card-addr">🚚 배송지: <%= rName %> · <%= addr %></div>

                    <% if (shipStep > 0) { %>
                        <div class="order-ship-tracker">
                            <span class="ship-step <%= shipStep >= 1 ? "done" : "" %> <%= shipStep == 1 ? "current" : "" %>">결제완료</span>
                            <span class="ship-arrow">›</span>
                            <span class="ship-step <%= shipStep >= 2 ? "done" : "" %> <%= shipStep == 2 ? "current" : "" %>">배송출발</span>
                            <span class="ship-arrow">›</span>
                            <span class="ship-step <%= shipStep >= 3 ? "done" : "" %> <%= shipStep == 3 ? "current" : "" %>">배송중</span>
                            <span class="ship-arrow">›</span>
                            <span class="ship-step <%= shipStep >= 4 ? "done" : "" %> <%= shipStep == 4 ? "current" : "" %>">배송도착</span>
                        </div>
                    <% } %>

                    <% if (isRefundRejected) { %>
                        <div class="order-status-notice order-status-notice--danger">
                            ❌ 환불 요청이 반려되었습니다.<%= !rejectReason.isEmpty() ? (" 사유: " + wadiz.order.payment.FundingWeb.html(rejectReason)) : "" %>
                        </div>
                    <% } else if (!subNotice.isEmpty()) { %>
                        <div class="order-status-notice <%= isDangerNotice ? "order-status-notice--danger" : "" %>">
                            <%= subNotice %>
                        </div>
                    <% } %>
                </div>
                <div class="order-card-right">
                    <div class="order-card-price <%= isDimmedCard ? "order-card-price--canceled" : "" %>">
                        <%= nf.format(amt) %>원
                    </div>
                    <div class="order-card-actions">
                        <a href="OrderDetail.wa?order_id=<%= o[0] %>" class="btn-order-detail">상세 보기 · 영수증</a>
                    </div>
                </div>
            </div>
            <% } %>

            <div id="orderFilterEmpty" class="panel mypage-empty-panel order-filter-empty">
			    선택한 상태에 해당하는 주문 내역이 없습니다.
			</div>
        <% } %>
    </div>

    <!-- 탭 2: 기본 배송지 관리 -->
    <div class="mypage-tab-content" id="tab-shipping">
        <%@ page import="wadiz.member.dao.DeliveryRequest,wadiz.order.payment.FundingWeb" %>
<%
    Map<String,String> editAddress = Collections.emptyMap();
    for (Map<String,String> row : addresses) {
        if (row.get("address_id").equals(request.getParameter("editAddress"))) editAddress = row;
    }
    String choice = editAddress.isEmpty() ? "DOOR" : "CUSTOM";
    for (DeliveryRequest option : DeliveryRequest.values()) {
        if (option != DeliveryRequest.CUSTOM && option.label.equals(editAddress.get("delivery_request"))) choice = option.name();
    }
    String csrf = (String)request.getAttribute("shippingCsrf");
%>
<div class="shipping-address-grid" id="defaultAddressSection">
    <section class="panel shipping-panel">
        <h3><i class="fa-solid fa-map-pin"></i> 배송지 등록 및 수정</h3><p class="ship-intro">펀딩 결제 시 사용할 배송지 정보를 입력해주세요.</p>
        <form action="MyPage.wa" method="post">
            <input type="hidden" name="mode" value="shippingSave">
            <input type="hidden" name="csrf" value="<%= csrf %>">
            <input type="hidden" name="address_id" value="<%= editAddress.getOrDefault("address_id","0") %>">
            <label>배송지 별칭 <em>*</em><input type="text" name="address_name" maxlength="50" required value="<%= FundingWeb.html(editAddress.get("address_name")) %>"></label>
            <div class="shipping-field-pair">
                <label>수령인 이름 <em>*</em><input type="text" name="receiver_name" maxlength="50" required value="<%= FundingWeb.html(editAddress.get("receiver_name")) %>"></label>
                <div class="ship-phone"><label for="shipPrefix">수령인 연락처 <em>*</em></label><div class="ship-digits"><select id="shipPrefix" aria-label="연락처 앞자리"><option>010</option></select> - <input inputmode="numeric" aria-label="가운데 자리" pattern="[0-9]{3,4}" maxlength="4" required> - <input inputmode="numeric" aria-label="끝자리" pattern="[0-9]{4}" maxlength="4" required></div><input type="hidden" name="receiver_phone" maxlength="30" required value="<%= FundingWeb.html(editAddress.get("receiver_phone")) %>"></div>
            </div>
            <div class="addr-row">
                <label>주소 <em>*</em><input type="hidden" name="address" id="shipBase" value="<%= FundingWeb.html(editAddress.get("address")) %>"><input type="text" maxlength="255" required readonly id="def_addr1" onclick="findDefaultShippingAddr()" value="<%= editAddress.isEmpty() ? "" : "(" + FundingWeb.html(editAddress.get("zipcode")) + ") " + FundingWeb.html(editAddress.get("address")) %>"></label>
                <button type="button" class="btn-addr" onclick="findDefaultShippingAddr()"><i class="fa-solid fa-magnifying-glass"></i> 주소 찾기</button>
            </div>
            <div class="shipping-field-pair">
                <label>상세주소<input type="text" name="detail_address" maxlength="100" id="def_addr2" value="<%= FundingWeb.html(editAddress.get("detail_address")) %>"></label>
                <label>우편번호<input type="text" name="zipcode" maxlength="5" required readonly id="shipping_zipcode" value="<%= FundingWeb.html(editAddress.get("zipcode")) %>"></label>
            </div>
            <label>📦 배송 요청사항
                <select name="request_choice" onchange="toggleShippingRequest(this)">
                    <% for (DeliveryRequest option : DeliveryRequest.values()) { %>
                    <option value="<%= option.name() %>" <%= option.name().equals(choice) ? "selected" : "" %>><%= option.label %></option>
                    <% } %>
                </select>
            </label>
            <label id="customRequestLabel" <%= "CUSTOM".equals(choice) ? "" : "hidden" %>>
                <textarea aria-label="배송 요청사항 직접입력" name="custom_request" maxlength="255" <%= "CUSTOM".equals(choice) ? "required" : "disabled" %>><%= "CUSTOM".equals(choice) ? FundingWeb.html(editAddress.get("delivery_request")) : "" %></textarea><small id="shipCount"></small>
            </label>
            <label><input type="checkbox" name="make_default" value="1" <%= "1".equals(editAddress.get("is_default")) ? "checked disabled" : "" %>> 기본 배송지로 설정</label>
            <button class="btn-pay btn-shipping-save"><i class="fa-regular fa-floppy-disk"></i> 배송지 저장하기</button>
            <% if (!editAddress.isEmpty()) { %><a href="MyPage.wa?tab=shipping">수정 취소</a><% } %>
        </form>
    </section>
    <section class="panel">
        <h3><i class="fa-solid fa-cube"></i> 저장된 배송지 <small>총 <%= addresses.size() %>개</small></h3>
        <% if (addresses.isEmpty()) { %><p>등록된 배송지가 없습니다.</p><% } %>
        <% for (Map<String,String> row : addresses) { %>
        <article class="shipping-entry <%= "1".equals(row.get("is_default")) ? "ship-primary" : "" %>">
            <strong><%= FundingWeb.html(row.get("address_name")) %></strong>
            <% if ("1".equals(row.get("is_default"))) { %><span class="shipping-sync-badge">기본 배송지</span><% } %>
            <form action="MyPage.wa" method="post">
                <input type="hidden" name="csrf" value="<%= csrf %>">
                <input type="hidden" name="address_id" value="<%= row.get("address_id") %>">
                <a href="MyPage.wa?tab=shipping&amp;editAddress=<%= row.get("address_id") %>">수정</a>
                <button name="mode" value="shippingDelete" onclick="return confirm('이 배송지를 삭제할까요?')">삭제</button>
                <% if (!"1".equals(row.get("is_default"))) { %><button name="mode" value="shippingDefault">☆ 기본 배송지로 설정</button><% } %>
            </form>
            <p><b>♙ 수령인</b><%= FundingWeb.html(row.get("receiver_name")) %></p><p><b>☎ 연락처</b><%= FundingWeb.html(row.get("receiver_phone")) %></p>
            <p><b>⚲ 주소</b>(<%= FundingWeb.html(row.get("zipcode")) %>) <%= FundingWeb.html(row.get("address")) %> <%= FundingWeb.html(row.get("detail_address")) %></p>
            <p><b>▤ 요청사항</b><%= FundingWeb.html(row.get("delivery_request")) %></p>

        </article>
        <% } %>
    </section>
</div>
        </div>

    <!-- 탭 3: 내가 만든 프로젝트 내역 -->
    <div class="mypage-tab-content" id="tab-projects">
        <div class="mypage-tab-top">
            <p class="mypage-tab-desc">내가 직접 개설 신청한 프로젝트의 심사 상태, 수정 권한, 취소 기록 및 실시간 모금 현황입니다.</p>
            <a href="Maker.wa" class="btn-new-project">+ 새 프로젝트 만들기</a>
        </div>

        <% if (myProjects.isEmpty()) { %>
            <div class="panel mypage-empty-panel">
                아직 개설한 프로젝트가 없습니다. 메이커 스튜디오에서 나만의 아이디어를 런칭해 보세요!<br><br>
                <a href="Maker.wa" class="mypage-empty-link">메이커 스튜디오 바로가기 →</a>
            </div>
        <% } else {
            for (ProductDTO mp : myProjects) {
                String st = mp.getStatus() != null ? mp.getStatus() : "APPROVED";
                boolean isCanceled = "CANCELED".equalsIgnoreCase(st);
                boolean isEditAllowed = "EDIT_ALLOWED".equalsIgnoreCase(st);
                boolean isEditReq = "EDIT_REQ".equalsIgnoreCase(st);
                boolean isCancelReq = "CANCEL_REQ".equalsIgnoreCase(st);

                String[] meta = projectMetaMap.get(mp.getId());
                String endDateStr = (meta != null && meta[0] != null) ? meta[0] : java.time.LocalDate.now().plusDays(Math.max(0, mp.getRemainingDay())).toString();
                String updDateStr = (meta != null && meta[2] != null && !"-".equals(meta[2])) ? meta[2] : "";

                String stLabel = "APPROVED".equalsIgnoreCase(st) ? "✅ 승인완료"
                               : ("REJECTED".equalsIgnoreCase(st) ? "❌ 심사반려"
                               : (isCanceled ? "🚫 취소 완료 (기록 보존)"
                               : (isEditAllowed ? "🔓 수정 권한 승인됨"
                               : (isCancelReq ? "⏳ 취소 승인 대기중"
                               : (isEditReq ? "⏳ 수정 승인 대기중" : "⏳ 심사대기")))));

                String cardClass = isCanceled ? "project-card--canceled" : (isEditAllowed ? "project-card--edit-allowed" : "");
                String badgeClass = isCanceled ? "status-badge--canceled" : (isEditAllowed ? "status-badge--edit" : "");

                String safeTitle = mp.getTitle() != null ? mp.getTitle().replace("\\", "\\\\").replace("'", "\\'").replace("\"", "&quot;") : "";
                String safeCore = mp.getCoreMessage() != null ? mp.getCoreMessage().replace("\\", "\\\\").replace("'", "\\'").replace("\"", "&quot;").replace("\r", " ").replace("\n", " ") : "";
        %>
            <div class="order-card <%= cardClass %>">
                <% if ("PENDING".equalsIgnoreCase(st)) { %>
                    <button type="button" class="project-review-trigger" aria-label="프로젝트 심사 상태 확인" onclick="document.getElementById('projectReviewDialog').showModal()">
                        <img src="<%= mp.getThumbnailUrl() %>" alt="썸네일" onerror="this.src='https://placehold.co/200x150/f1f3f5/adb5bd?text=S-M-L';">
                    </button>
                <% } else { %>
                <a href="<%= isCanceled ? "javascript:void(0)" : ("Detail.wa?id=" + mp.getId()) %>" class="<%= isCanceled ? "project-link--disabled" : "" %>">
                    <img src="<%= mp.getThumbnailUrl() %>" alt="썸네일" onerror="this.src='https://placehold.co/200x150/f1f3f5/adb5bd?text=S-M-L';">
                </a>
                <% } %>
                <div class="order-card-body">
                    <div class="project-meta-row">
                        <span class="status-badge <%= st %> <%= badgeClass %>"><%= stLabel %></span>
                        <span class="project-meta-text">
                            프로젝트 #<%= mp.getId() %> · <%= mp.getCategory() %> ·
                            <% if (isCanceled) { %>
                                <strong class="project-text-canceled">취소 처리됨</strong>
                            <% } else if (mp.getRemainingDay() <= 0) { %>
                                <strong class="project-text-expired">기간 만료 (<%= endDateStr %>)</strong>
                            <% } else { %>
                                종료일 <strong><%= endDateStr %></strong> (D-<%= mp.getRemainingDay() %>일)
                            <% } %>
                        </span>
                    </div>
                    <h4 class="order-card-title <%= isCanceled ? "project-title-canceled" : "" %>">
                        <% if ("PENDING".equalsIgnoreCase(st)) { %>
                            <button type="button" class="project-review-trigger" onclick="document.getElementById('projectReviewDialog').showModal()">
                                <%= mp.getTitle() %>
                            </button>
                        <% } else { %>
                        <a href="<%= isCanceled ? "javascript:void(0)" : ("Detail.wa?id=" + mp.getId()) %>"
                           class="<%= isCanceled ? "project-link--disabled" : "" %>"><%= mp.getTitle() %></a>
                        <% } %>
                    </h4>
                    <div class="project-target-row">
                        목표 금액: <strong><%= nf.format(mp.getTargetAmount()) %>원</strong>
                        <% if (!updDateStr.isEmpty()) { %>
                            <span class="project-updated-text">· 최근 반영: <%= updDateStr %></span>
                        <% } %>
                    </div>
                    <% if (isCanceled) { %>
                        <div class="project-note-canceled">📌 관리자 승인으로 취소된 프로젝트입니다. (기존 기록 보존)</div>
                    <% } else if (isEditAllowed) { %>
                        <div class="project-note-edit">✨ 관리자가 수정 권한을 승인했습니다! 우측 버튼으로 제목·금액·종료일을 직접 수정하세요.</div>
                    <% } %>
                </div>
                <div class="order-card-right">
                    <div>
                        <div class="project-amount <%= isCanceled ? "project-amount--canceled" : "" %>">
                            <%= nf.format(mp.getTotalAmount()) %>원
                        </div>
                        <div class="project-rate-text">
                            달성률 <%= nf.format(mp.getAchievementRate()) %>% (서포터 <%= mp.getSupporters() %>명)
                        </div>
                    </div>
                    <div class="project-actions-row">
                        <% if (isCanceled) { %>
                            <button type="button" disabled class="btn-proj-canceled">🚫 취소 완료됨</button>
                        <% } else { %>
                            <a href="MakerManage.wa?id=<%= mp.getId() %>" class="btn-proj-manage">📊 판매자 관리</a>
                            <% if (isEditAllowed) { %>
                                <button type="button"
                                        onclick="openApplyEditModal(<%= mp.getId() %>, '<%= safeTitle %>', '<%= safeCore %>', <%= mp.getTargetAmount() %>, <%= mp.getTotalAmount() %>, '<%= endDateStr %>', <%= mp.getRemainingDay() %>)"
                                        class="btn-proj-edit-now">✏️ 지금 프로젝트 수정하기</button>
                            <% } else if (isEditReq) { %>
                                <button type="button" disabled class="btn-proj-wait-edit">⏳ 수정 승인 대기중</button>
                            <% } else if (isCancelReq) { %>
                                <button type="button" disabled class="btn-proj-wait-cancel">⏳ 취소 승인 대기중</button>
                            <% } %>
                        <% } %>
                    </div>
                </div>
            </div>
        <%  }
           } %>
    </div>

    <!-- 탭 4: 나의 시청 기록 -->
    <div class="mypage-tab-content" id="tab-history">
        <div class="mypage-tab-top">
            <p class="mypage-tab-desc">최근 상세 페이지를 방문하여 시청한 프로젝트 기록입니다.</p>
            <button type="button" onclick="clearMyWatchHistory()" class="btn-clear-history">🗑️ 시청 기록 전체 삭제</button>
        </div>
        <div id="mypageWatchGrid" class="watch-grid"></div>
    </div>

    <!-- 탭 5: 개인정보 수정 -->
    <div class="mypage-tab-content" id="tab-profile">
        <% if (!profileVerified) { %>
            <div class="panel profile-verify-panel">
                <div class="profile-verify-icon">🔒</div>
                <h3 class="profile-verify-title">비밀번호 재확인</h3>
                <p class="profile-verify-desc">
                    회원님의 개인정보를 안전하게 보호하기 위해<br>현재 비밀번호를 다시 한 번 입력해 주세요.
                </p>

                <% if (request.getParameter("pwError") != null) { %>
                    <div class="profile-pw-error">
                        <i class="fa-solid fa-circle-exclamation"></i> 비밀번호가 올바르지 않습니다. 다시 시도해 주세요.
                    </div>
                <% } %>

                <form action="MyPage.wa" method="post">
                    <input type="hidden" name="mode" value="verifyPassword">
                    <input type="hidden" name="tab" value="profile">
                    <input type="password" name="check_password" class="input-field profile-pw-input" placeholder="현재 비밀번호 입력" required autofocus>
                    <button type="submit" class="btn-pay btn-pay--flush">비밀번호 확인</button>
                </form>
            </div>
        <% } else { %>
            <div class="panel profile-edit-panel">
                <div class="profile-edit-head">
                    <h3>⚙️ 내 정보 수정</h3>
                    <% if (isSocialUser) { %>
                        <span class="profile-badge-social">🔗 <%= socialProvider %> 연동 계정</span>
                    <% } else { %>
                        <span class="profile-badge-verified">✔ 비밀번호 인증 완료</span>
                    <% } %>
                </div>
                <p class="profile-edit-sub">회원정보에 사용할 연락처와 자택 주소를 수정할 수 있습니다.</p>

                <form action="MyPage.wa" method="post" onsubmit="return validateProfileForm();">
                    <input type="hidden" name="mode" value="updateProfile">

                    <label>아이디 (변경 불가)</label>
                    <input type="text" value="<%= userId %>" disabled class="profile-id-disabled">

                    <label>이름 (닉네임) *</label>
                    <input type="text" name="name" id="mp_name" value="<%= userName %>" required>

                    <label>이메일 주소 *</label>
                    <input type="hidden" name="email" id="mp_email" value="<%= userEmail %>">
                    <div class="profile-email-row">
                        <input type="text" id="mp_email_id" placeholder="이메일 아이디" class="join-flex-input" required>
                        <span class="join-email-at">@</span>
                        <select id="mp_email_domain" onchange="toggleCustomDomain('mp')" class="join-flex-input">
                            <option value="gmail.com">gmail.com</option>
                            <option value="naver.com">naver.com</option>
                            <option value="outlook.com">outlook.com</option>
                            <option value="daum.net">daum.net</option>
                            <option value="kakao.com">kakao.com</option>
                            <option value="DIRECT">직접 입력</option>
                        </select>
                    </div>
                    <input type="text" id="mp_email_custom" placeholder="도메인 직접 입력 (예: company.co.kr)" class="profile-email-custom">

                    <label>연락처 (휴대폰 번호) *</label>
                    <input type="hidden" name="phone" id="mp_phone" value="<%= userPhone %>">
                    <div class="profile-phone-row">
                        <input type="text" value="010" readonly class="join-phone-prefix">
                        <span class="join-phone-dash">-</span>
                        <input type="text" id="mp_phone_mid" inputmode="numeric" maxlength="4" placeholder="0000"
                               oninput="onlyNum4(this, 'mp_phone_last')" class="join-phone-input" required>
                        <span class="join-phone-dash">-</span>
                        <input type="text" id="mp_phone_last" inputmode="numeric" maxlength="4" placeholder="0000"
                               oninput="onlyNum4(this, null)" class="join-phone-input" required>
                    </div>

                    <label>자택 주소 *</label>
                    <div class="addr-row profile-addr-row">
                        <input type="text" name="address" id="mp_address" value="<%= userAddr %>" required>
                        <button type="button" class="btn-addr" onclick="findMyPageAddr()">우편번호 검색</button>
                    </div>

                    <% if (isSocialUser) { %>
                        <div class="profile-social-notice">
                            🔒 <strong><%= socialProvider %> 소셜 로그인 연동 계정</strong>입니다. 비밀번호는 해당 플랫폼에서 관리되므로 별도 변경이 필요하지 않습니다.
                        </div>
                    <% } else { %>
                        <div class="profile-pw-section">
                            <label>새 비밀번호 (변경할 경우에만 입력)</label>
                            <input type="password" name="new_password" id="mp_pw1" placeholder="변경하지 않으려면 비워두세요">

                            <label>새 비밀번호 확인</label>
                            <input type="password" id="mp_pw2" placeholder="새 비밀번호 재입력">
                        </div>
                    <% } %>

                    <button type="submit" class="btn-pay btn-profile-save">개인정보 저장하기</button>
                </form>
                <div class="profile-withdraw-row">
                    <span class="profile-withdraw-text">S-M-L 서비스를 더 이상 이용하지 않으시나요?</span>
                    <button type="button" onclick="document.getElementById('withdrawModal').classList.add('active')" class="btn-withdraw-open">
                        회원 탈퇴
                    </button>
                </div>
            </div>
        <% } %>
    </div>
</div>

<!-- [모달 1] 수정 권한 신청 모달 -->
<dialog id="projectReviewDialog" class="modal-box mp-modal-sm project-review-dialog" aria-labelledby="projectReviewTitle" aria-describedby="projectReviewDescription">
    <form method="dialog">
        <button type="submit" class="modal-close" aria-label="닫기">&times;</button>
        <h3 id="projectReviewTitle" class="mp-modal-title">프로젝트 심사 중입니다</h3>
        <p id="projectReviewDescription" class="mp-modal-sub">심사가 완료되면 프로젝트 상세 페이지를 확인할 수 있습니다.</p>
        <button type="submit" class="btn-pay" autofocus>확인</button>
    </form>
</dialog>

<div id="requestEditModal" class="modal-overlay">
    <div class="modal-box mp-modal-sm">
        <button type="button" class="modal-close" onclick="closeModalById('requestEditModal')">&times;</button>
        <h3 class="mp-modal-title">✏️ 프로젝트 수정 권한 신청</h3>
        <p id="req_edit_target_title" class="mp-modal-sub"></p>
        <form action="MyPage.wa" method="post">
            <input type="hidden" name="mode" value="editProject">
            <input type="hidden" name="product_id" id="req_edit_proj_id">
            <label class="input-label">수정 요청 사유 (관리자 검토용) *</label>
            <textarea name="edit_reason" id="req_edit_reason" class="input-field mp-modal-field--lg" rows="3"
                      placeholder="예: 리워드 목표 금액 조정 및 프로젝트 종료일 연장을 위해 수정을 요청합니다." required></textarea>
            <button type="submit" class="btn-pay btn-pay--flush">관리자에게 수정 권한 신청하기</button>
        </form>
    </div>
</div>

<!-- [모달 1-2] 취소 신청 모달 -->
<div id="requestCancelModal" class="modal-overlay">
    <div class="modal-box mp-modal-sm">
        <button type="button" class="modal-close" onclick="closeModalById('requestCancelModal')">&times;</button>
        <h3 class="mp-modal-title mp-modal-title--danger">🚫 프로젝트 취소 신청</h3>
        <p id="req_cancel_target_title" class="mp-modal-sub"></p>
        <form action="MyPage.wa" method="post">
            <input type="hidden" name="mode" value="cancelProject">
            <input type="hidden" name="product_id" id="req_cancel_proj_id">
            <label class="input-label">취소 요청 사유 (관리자 검토용) *</label>
            <textarea name="cancel_reason" id="req_cancel_reason" class="input-field mp-modal-field--lg" rows="3"
                      placeholder="예: 일정 및 제작 사정으로 인한 프로젝트 취소를 요청합니다." required></textarea>
            <button type="submit" class="btn-pay btn-pay--danger">관리자에게 취소 신청하기</button>
        </form>
    </div>
</div>

<!-- [모달 2] 실제 프로젝트 수정 모달 -->
<div id="applyEditModal" class="modal-overlay">
    <div class="modal-box mp-modal-md">
        <button type="button" class="modal-close" onclick="closeModalById('applyEditModal')">&times;</button>
        <h3 class="mp-modal-title mp-modal-title--green">🔓 프로젝트 수정 (관리자 권한 승인됨)</h3>
        <p class="mp-modal-sub mp-modal-sub--sm">
            금액과 종료일을 수정하면 DB의 기존 값과 달성률·남은 기간이 즉시 동기화되며 변경 이력이 기록됩니다.
        </p>
        <form action="MyPage.wa" method="post">
            <input type="hidden" name="mode" value="applyEditProject">
            <input type="hidden" name="product_id" id="apply_proj_id">

            <label class="input-label">프로젝트 제목 *</label>
            <input type="text" name="edit_title" id="apply_proj_title" class="input-field mp-modal-field" required>

            <label class="input-label">핵심 스토리 요약 *</label>
            <textarea name="edit_core_message" id="apply_proj_core" class="input-field mp-modal-field" rows="3" required></textarea>

            <div class="mp-modal-grid">
                <div>
                    <label class="input-label">목표 펀딩 금액 (원) *</label>
                    <input type="number" name="edit_target_amount" id="apply_proj_target" class="input-field" min="10000" step="10000" required>
                </div>
                <div>
                    <label class="input-label">현재 펀딩 금액 (원) *</label>
                    <input type="number" name="edit_total_amount" id="apply_proj_total" class="input-field" min="0" step="1000" required>
                </div>
            </div>

            <div class="mp-modal-grid mp-modal-grid--lg">
                <div>
                    <label class="input-label">프로젝트 종료일 *</label>
                    <input type="date" name="edit_end_date" id="apply_proj_end_date" class="input-field" onchange="syncDaysFromEndDate()" required>
                </div>
                <div>
                    <label class="input-label">남은 기간 (자동 계산, 일)</label>
                    <input type="number" name="edit_remaining_day" id="apply_proj_rem_day" class="input-field" min="0" oninput="syncEndDateFromDays()" required>
                </div>
            </div>

            <button type="submit" class="btn-pay btn-pay--mint">💾 수정 내용 DB에 즉시 반영하기</button>
        </form>
    </div>
</div>

<!-- [모달 3] 회원 탈퇴 확인 모달 -->
<div id="withdrawModal" class="modal-overlay">
    <div class="modal-box mp-modal-sm">
        <button type="button" class="modal-close" onclick="closeModalById('withdrawModal')">&times;</button>
        <h3 class="mp-modal-title mp-modal-title--danger">⚠️ 회원 탈퇴 안내</h3>
        <div class="withdraw-notice-box">
            • 탈퇴 시 해당 계정으로는 다시 로그인할 수 없습니다.<br>
            • 기존 펀딩 참여·주문 내역은 전자상거래 법령에 따라 안전하게 보관됩니다.
        </div>
        <form action="MyPage.wa" method="post" onsubmit="return confirm('정말로 회원 탈퇴를 진행하시겠습니까?');">
            <input type="hidden" name="mode" value="withdraw">

            <label class="input-label">탈퇴 사유</label>
            <select name="withdraw_reason" class="input-field withdraw-select">
                <option value="서비스 이용 빈도 감소">서비스 이용 빈도 감소</option>
                <option value="원하는 프로젝트 부족">원하는 프로젝트 부족</option>
                <option value="결제/배송 불편">결제 및 배송 이용 불편</option>
                <option value="개인정보 보호 우려">개인정보 보호 우려</option>
                <option value="기타 사유">기타 사유</option>
            </select>

            <label class="withdraw-agree-label">
                <input type="checkbox" required>
                <span>위 안내 사항을 모두 확인했으며 탈퇴에 동의합니다.</span>
            </label>

            <div class="withdraw-btn-grid">
                <button type="button" onclick="closeModalById('withdrawModal')" class="btn-withdraw-cancel">취소</button>
                <button type="submit" class="btn-withdraw-confirm">탈퇴하기</button>
            </div>
        </form>
    </div>
</div>

<%@ include file="wadiz_footer.jsp" %>
<script src="<%= request.getContextPath() %>/js/wadiz_mypage.js?v=status1" defer></script>
</body>
</html>
