<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" import="java.util.Map,wadiz.order.payment.FundingWeb" %>
<%
    Map<?, ?> d = (Map<?, ?>) request.getAttribute("orderDetail");
    if (d == null) {
        response.sendError(404);
        return;
    }

    String paymentStatus = (String) d.get("paymentStatus");
    boolean refunded = "REFUNDED".equals(paymentStatus) || "REFUNDED".equals(d.get("refundStatus"))
            || d.get("completedRefundAt") != null;
    boolean paid = !refunded && "SUCCESS".equals(paymentStatus);
    String statusLabel = refunded ? "환불 완료" : FundingWeb.status(paymentStatus);
    String orderId = FundingWeb.html(d.get("orderId"));
    String productId = FundingWeb.html(d.get("productId"));
    String quantity = FundingWeb.html(d.get("quantity"));
    String amount = String.format("%,d", Long.parseLong((String) d.get("amount")));
%>
<!doctype html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>주문·펀딩 상세 내역 (#<%= orderId %>) - S-M-L</title>
    <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css">
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/wadiz_style.css?v=12">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/reserved_detail.css?v=1">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/buyer_refund.css">
</head>
<body>
<header class="reserved-header no-print">
    <div class="inner">
        <a class="logo" href="Main.wa">S-M-L 주문상세</a>
        <a class="reserved-back" href="MyPage.wa?tab=orders">← 마이페이지로 돌아가기</a>
    </div>
</header>

<main class="container reserved-detail no-print">
    <section class="panel reserved-top">
        <div>
            <span class="reserved-order-no">주문번호 #<%= orderId %></span>
            <span class="badge <%= refunded ? "refund-complete" : paid ? "APPROVED" : "PENDING" %>"><%= statusLabel %></span>
            <div class="reserved-date">참여 일시: <%= FundingWeb.html(d.get("fundedAt")) %></div>
        </div>
        <% if (paid || refunded) { %>
            <div class="reserved-actions">
                <button type="button" onclick="openReceiptModal()"><%= refunded ? "환불 전표 보기" : "🧾 전자 영수증(결제 내역)" %></button>
                <% if (paid) { %><button type="button" class="reserved-track" data-order-id="<%= orderId %>" onclick="openTrackingModal(this.dataset.orderId)">🚚 실시간 배송 조회</button><% } %>
            </div>
        <% } %>
    </section>

    <div class="panel">
        <h3>🎁 1. 펀딩 참여 프로젝트 및 리워드 옵션</h3>
        <div class="reserved-project">
            <img src="<%= FundingWeb.html(d.get("thumbnailUrl")) %>" class="reserved-project-thumb"
                 onerror="this.src='https://placehold.co/160x120/f1f3f5/adb5bd?text=S-M-L';">
            <div class="reserved-project-info">
                <div class="reserved-project-meta"><%= FundingWeb.html(d.get("category")) %> · <%= FundingWeb.html(d.get("maker")) %></div>
                <a href="Detail.wa?id=<%= productId %>" class="reserved-project-title">
                    <%= FundingWeb.html(d.get("title")) %>
                </a>
                <div class="reserved-project-option">
                    선택 옵션: <strong><%= FundingWeb.html(d.get("rewardName")) %></strong> &nbsp;|&nbsp; 수량: <strong><%= quantity %>개</strong>
                </div>
            </div>
            <div class="reserved-project-link">
                <a href="Detail.wa?id=<%= productId %>" class="order-detail-link">
                    상세 페이지 보기 →
                </a>
            </div>
        </div>
    </div>

    <div class="reserved-grid">
        <section class="panel">
            <h3>💳 2. 결제 수단 및 금액 명세</h3>
            <div class="receipt-kv-row"><span>결제 수단</span><strong><%= FundingWeb.html(d.get("paymentMethod")) %></strong></div>
            <div class="receipt-kv-row"><span>수량</span><span><%= quantity %>개</span></div>
            <div class="reserved-total">
                <span><%= paid ? "총 결제 금액" : "신청 금액" %></span>
                <strong><%= amount %>원</strong>
            </div>
        </section>

        <section class="panel">
            <h3>🚚 3. 리워드 수령인 및 배송지</h3>
            <div class="receipt-kv-row"><span>수령인 성함</span><strong><%= FundingWeb.html(d.get("receiverName")) %></strong></div>
            <div class="receipt-kv-row"><span>연락처</span><strong><%= FundingWeb.html(d.get("receiverPhone")) %></strong></div>
            <div class="reserved-muted-box">
                <span class="reserved-muted-label">배송지 주소 및 요청사항</span>
                <%= FundingWeb.html(d.get("address")) %>
            </div>
            <%
            String refundState = refunded ? "REFUNDED" : (String)d.get("refundStatus");
            String projectState = (String)d.get("projectStatus");
            boolean fundingOpen = "OPEN".equals(d.get("fundingState"));
            boolean requestable = !refunded && "SUCCESS".equals(d.get("paymentStatus"))
                    && (fundingOpen || "SUCCESS".equals(d.get("fundingState"))) && projectState != null
                    && !"CANCELED".equals(projectState) && !"CANCEL_REQ".equals(projectState)
                    && (refundState == null || "REJECTED".equals(refundState) || "CANCELED".equals(refundState));
            %>
            <div id="buyer-refund" class="buyer-refund-action">
            <% if ("REFUNDED".equals(refundState)) { %>
                <span class="reserved-refund-done">환불 완료</span>
            <% } else if (refundState != null) { %>
                <span>환불 신청 · <%= Map.of("PENDING","접수", "APPROVED","승인", "REFUNDED","환불 완료", "REJECTED","반려", "CANCELED","취소").getOrDefault(refundState,"처리 중") %></span>
            <% } %>
            <% if (requestable) { %>
                <button type="button" class="order-detail-link compact" onclick="document.getElementById('refundRequestDialog').showModal()">환불 신청</button>
            <% } %>
            </div>
            <% if (requestable) { %>
            <dialog id="refundRequestDialog" aria-labelledby="refundTitle">
                <form method="post" action="OrderDetail.wa">
                    <h3 id="refundTitle">환불 신청</h3>
                    <p class="refund-note"><%= fundingOpen ? "펀딩 성공 전에는 취소 수수료가 없습니다." : "펀딩 성공 후 단순 변심으로 환불을 신청하면 결제 금액의 20%를 구매자가 수수료로 부담합니다." %></p>
                    <input type="hidden" name="mode" value="requestRefund">
                    <input type="hidden" name="order_id" value="<%= orderId %>">
                    <input type="hidden" name="csrf" value="<%= FundingWeb.csrf(session) %>">
                    <label>귀책 구분
                        <select name="category" id="buyerRefundCategory" onchange="updateBuyerReasonOptions()" required>
                            <option value="">선택해 주세요</option>
                            <option value="CHANGE_OF_MIND">단순 변심 (구매자 귀책)</option>
                            <option value="SELLER_FAULT">상품 하자 · 배송 문제 (판매자 귀책)</option>
                        </select>
                    </label>
                    <label>세부 환불 사유
                        <select name="reason_code" id="buyerRefundCode" onchange="toggleBuyerDetailRequired()" required>
                            <option value="">귀책 구분을 먼저 선택해 주세요</option>
                        </select>
                    </label>
                    <label>상세 사유 <small id="buyerDetailReqHint">(선택 입력)</small>
                        <textarea name="reason" id="buyerRefundDetail" rows="4" maxlength="900" placeholder="환불 사유를 구체적으로 입력해 주세요."></textarea>
                    </label>
                    <div class="refund-buttons">
                        <button type="button" class="order-detail-link" onclick="this.closest('dialog').close()">취소</button>
                        <button type="submit" class="order-detail-link refund-submit">환불 신청</button>
                    </div>
                </form>
            </dialog>
            <script>
                function updateBuyerReasonOptions() {
                    var cat = document.getElementById('buyerRefundCategory').value;
                    var sel = document.getElementById('buyerRefundCode');
                    var map = {
                        CHANGE_OF_MIND: ['단순 변심', '옵션·수량 선택 실수', '타 상품 구매', '기타 (직접 입력)'],
                        SELLER_FAULT: ['배송 지연', '상품 불량 / 파손', '오배송 / 구성품 누락', '프로젝트 설명과 상이', '기타 (직접 입력)']
                    };
                    var list = map[cat] || [];
                    sel.innerHTML = '<option value="">세부 사유를 선택해 주세요</option>';
                    for (var i = 0; i < list.length; i++) {
                        var opt = document.createElement('option');
                        opt.value = list[i];
                        opt.textContent = list[i];
                        sel.appendChild(opt);
                    }
                    toggleBuyerDetailRequired();
                }
                function toggleBuyerDetailRequired() {
                    var cat = document.getElementById('buyerRefundCategory').value;
                    var code = document.getElementById('buyerRefundCode').value;
                    var detail = document.getElementById('buyerRefundDetail');
                    var hint = document.getElementById('buyerDetailReqHint');
                    var need = (cat === 'SELLER_FAULT' || code === '기타 (직접 입력)');
                    detail.required = need;
                    hint.textContent = need ? '(필수 입력)' : '(선택 입력)';
                }
            </script>
            <% } %>
            <% if ("PENDING".equals(paymentStatus)) { %>
                <form class="reserved-cancel" action="OrderProcess.wa" method="post">
                    <input type="hidden" name="mode" value="cancel">
                    <input type="hidden" name="csrf" value="<%= FundingWeb.csrf(session) %>">
                    <input type="hidden" name="order_id" value="<%= orderId %>">
                    <button type="submit" class="order-detail-link compact">펀딩 신청 취소</button>
                </form>
            <% } %>
        </section>
    </div>
</main>

<% if (paid || refunded) { %>
    <div id="receiptPrintModal" class="modal-overlay reserved-modal">
        <div class="modal-box reserved-receipt-box" role="dialog" aria-modal="true" aria-labelledby="reservedReceiptTitle">
            <button type="button" class="modal-close no-print" onclick="closeReceiptModal()" aria-label="닫기">&times;</button>
            <div class="receipt-paper-box">
                <div class="reserved-receipt-head">
                    <div>
                        <span class="reserved-muted-label">S-M-L ELECTRONIC RECEIPT</span>
                        <h3 id="reservedReceiptTitle" class="reserved-receipt-title"><%= refunded ? "환불 전표" : "결제 내역" %></h3>
                    </div>
                    <span class="receipt-stamp-badge"><%= statusLabel %></span>
                </div>
                <div class="receipt-dashed-line"></div>
                <div class="receipt-kv-row"><span>주문번호</span><strong>#<%= orderId %></strong></div>
                <div class="receipt-kv-row"><span>참여 일시</span><span><%= FundingWeb.html(d.get("fundedAt")) %></span></div>
                <div class="receipt-kv-row"><span>결제 수단</span><strong><%= FundingWeb.html(d.get("paymentMethod")) %></strong></div>
                <div class="receipt-kv-row"><span>구매자(수령인)</span><span><%= FundingWeb.html(d.get("receiverName")) %></span></div>
                <div class="receipt-dashed-line"></div>
                <span class="reserved-muted-label">품목명 (프로젝트 및 리워드)</span>
                <strong><%= FundingWeb.html(d.get("title")) %></strong>
                <div>옵션: <%= FundingWeb.html(d.get("rewardName")) %> (<%= quantity %>개)</div>
                <div class="reserved-muted-box reserved-receipt-total"><span><%= refunded ? "주문 금액" : "합계 금액" %></span><strong><%= amount %>원</strong></div>
                <div class="receipt-dashed-line"></div>
                
                
                <% if (refunded) {
                    String rfType = (String) d.get("refundType");
                    String rfRawReason = (String) d.get("refundReason");
                    String rfHandledBy = (String) d.get("refundHandledBy");
                    String[] rfParsed = FundingWeb.parseReason(rfRawReason);
                %>
                <div class="receipt-kv-row"><span>환불 금액</span><strong><%= d.get("completedRefundAmount")==null ? amount + "원" : String.format("%,d원",Long.parseLong((String)d.get("completedRefundAmount"))) %></strong></div>
                <div class="receipt-kv-row"><span>환불 처리 일시</span><span><%= d.get("completedRefundAt")==null ? "기록 없음" : FundingWeb.html(d.get("completedRefundAt")) %></span></div>
                <div class="receipt-dashed-line"></div>
                <div class="receipt-kv-row"><span>환불 주체</span><strong><%= FundingWeb.html(FundingWeb.refundTypeLabel(rfType)) %></strong></div>
                <div class="receipt-kv-row"><span>환불 사유 유형</span><strong><%= FundingWeb.html(rfParsed[0]) %></strong></div>
                <% if (rfParsed[1] != null && !rfParsed[1].isEmpty()) { %>
                <div class="reserved-muted-box">
                    <span class="reserved-muted-label">상세 환불 사유</span>
                    <%= FundingWeb.html(rfParsed[1]) %>
                </div>
                <% } %>
                <% if (rfHandledBy != null && !rfHandledBy.trim().isEmpty()) { %>
                <div class="receipt-kv-row"><span>처리 담당</span><span><%= FundingWeb.html(rfHandledBy) %></span></div>
                <% } %>
                <% } %>
                <p class="reserved-muted-label">주문 결제 내역입니다. 결제사 매출전표는 이 화면에서 조회할 수 없습니다.</p>
            </div>
            <div class="reserved-modal-actions no-print">
                <button type="button" onclick="window.print()" class="btn-login btn-receipt-print">🖨️ 인쇄 / PDF 저장</button>
                <button type="button" onclick="closeReceiptModal()" class="btn-login btn-receipt-close">닫기</button>
            </div>
        </div>
    </div>
<% } %>

<% if (paid) { %>
    <div id="deliveryTrackingModal" class="modal-overlay reserved-modal no-print">
        <div class="modal-box reserved-tracking-box" role="dialog" aria-modal="true" aria-labelledby="reservedTrackingTitle">
            <button type="button" class="modal-close" onclick="closeTrackingModal()" aria-label="닫기">&times;</button>
            <h3 id="reservedTrackingTitle" class="reserved-dialog-title">🚚 실시간 리워드 배송 조회</h3>
            <div class="tracking-summary-banner">
                <div><strong>운송장 번호</strong><div data-number></div></div><strong data-status></strong>
            </div>
            <div class="tracking-step-bar reserved-tracking-steps">
                <div><div class="tracking-step-circle"><i class="fa-solid fa-box" aria-hidden="true"></i></div>상품인수</div>
                <div><div class="tracking-step-circle"><i class="fa-solid fa-truck-fast" aria-hidden="true"></i></div>상품이동중</div>
                <div><div class="tracking-step-circle"><i class="fa-solid fa-location-dot" aria-hidden="true"></i></div>배달지도착</div>
                <div><div class="tracking-step-circle"><i class="fa-solid fa-house-circle-check" aria-hidden="true"></i></div>배송완료</div>
            </div>
            <div class="reserved-muted-box reserved-tracking-unavailable">
                <div class="tracking-log-list"></div>
            </div>
            <button type="button" onclick="closeTrackingModal()" class="btn-login reserved-tracking-confirm">확인</button>
        </div>
    </div>
    <script src="<%= request.getContextPath() %>/js/wadiz_delivery.js?v=1"></script>
<% } %>
<% if (paid || refunded) { %>
    <script src="<%= request.getContextPath() %>/js/wadiz_reserved_detail.js?v=1"></script>
<% } %>
</body>
</html>