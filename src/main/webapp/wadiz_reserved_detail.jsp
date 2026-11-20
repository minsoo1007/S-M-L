<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" import="java.util.Map,wadiz.order.payment.FundingWeb" %>
<%
    Map<?, ?> d = (Map<?, ?>) request.getAttribute("orderDetail");
    if (d == null) {
        response.sendError(404);
        return;
    }

    String paymentStatus = (String) d.get("paymentStatus");
    boolean paid = "SUCCESS".equals(paymentStatus);
    String statusLabel = FundingWeb.status(paymentStatus);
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
    <link rel="stylesheet" href="wadiz_style.css?v=12">
    <style>
        .reserved-header .inner, .reserved-detail { max-width: 860px; }
        .reserved-detail { margin-top: 28px; }
        .reserved-header .inner, .reserved-top, .reserved-actions {
            display: flex; align-items: center; flex-wrap: wrap; gap: 8px;
        }
        .reserved-header .inner, .reserved-top { justify-content: space-between; }
        .reserved-back { font-size: 14px; font-weight: 700; color: #495057; }
        .reserved-order-no { font-size: 13px; font-weight: 800; color: #868e96; }
        .reserved-date { margin-top: 4px; font-size: 18px; font-weight: 900; }
        .reserved-actions button {
            padding: 10px 15px; border-radius: 8px; font-size: 13px;
            font-weight: 800; cursor: pointer; border: 1px solid #212529;
            background: #fff; color: #212529;
        }
        .reserved-actions .reserved-track { background: #00c4c4; border-color: #00c4c4; color: #fff; }
        .reserved-project { display: flex; align-items: center; flex-wrap: wrap; gap: 18px; }
        .reserved-project-info { flex: 1 1 160px; min-width: 0; overflow-wrap: anywhere; }
        .reserved-grid { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 20px; }
        .reserved-grid .receipt-kv-row, .receipt-paper-box .receipt-kv-row { gap: 12px; }
        .reserved-grid .receipt-kv-row > :last-child,
        .receipt-paper-box .receipt-kv-row > :last-child { text-align: right; overflow-wrap: anywhere; }
        .reserved-total {
            display: flex; align-items: center; justify-content: space-between; gap: 12px;
            border-top: 1px dashed #ced4da; margin-top: 12px; padding-top: 12px; font-weight: 900;
        }
        .reserved-total strong { font-size: 22px; color: #00c4c4; }
        .reserved-muted-box { background: #f8f9fa; border-radius: 8px; padding: 12px; }
        .reserved-muted-label { display: block; color: #868e96; font-size: 12px; font-weight: 700; }
        .reserved-cancel { margin-top: 14px; text-align: right; }
        .reserved-dialog-title { margin: 0 24px 14px 0; font-size: 18px; font-weight: 900; }
        .reserved-modal .modal-box { max-height: 100%; overflow: auto; }
        .reserved-modal .modal-close { z-index: 1; }
        .reserved-receipt-total {
            display: flex; align-items: center; justify-content: space-between;
            gap: 12px; margin-top: 12px; font-weight: 800;
        }
        .reserved-receipt-total strong { font-size: 20px; color: #00c4c4; }
        .reserved-modal-actions { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; margin-top: 16px; }
        .reserved-modal-actions .btn-login { margin: 0; padding: 12px; font-size: 13.5px; }
        .reserved-tracking-unavailable { margin-bottom: 16px; border: 1px solid #e9ecef; }
        @media (max-width: 640px) {
            .reserved-grid { grid-template-columns: 1fr; gap: 0; }
        }
        @media print {
            #receiptPrintModal .modal-box { max-height: none; overflow: visible; box-shadow: none; }
        }
    </style>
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
            <span class="badge <%= paid ? "APPROVED" : "PENDING" %>"><%= statusLabel %></span>
            <div class="reserved-date">참여 일시: <%= FundingWeb.html(d.get("fundedAt")) %></div>
        </div>
        <% if (paid) { %>
            <div class="reserved-actions">
                <button type="button" onclick="openReceiptModal()">🧾 전자 영수증(결제 내역)</button>
                <button type="button" class="reserved-track" onclick="openTrackingModal()">🚚 실시간 배송 조회</button>
            </div>
        <% } %>
    </section>

    <div class="panel">
        <h3>🎁 1. 펀딩 참여 프로젝트 및 리워드 옵션</h3>
        <div class="reserved-project">
            <img src="<%= FundingWeb.html(d.get("thumbnailUrl")) %>" style="width:120px; height:90px; object-fit:cover; border-radius:10px; border:1px solid #e9ecef;" onerror="this.src='https://placehold.co/160x120/f1f3f5/adb5bd?text=S-M-L';">
            <div class="reserved-project-info">
                <div style="font-size:12px; font-weight:800; color:#00c4c4;"><%= FundingWeb.html(d.get("category")) %> · <%= FundingWeb.html(d.get("maker")) %></div>
                <a href="Detail.wa?id=<%= productId %>" style="font-size:17px; font-weight:800; color:#212529; text-decoration:none; display:block; margin:4px 0;">
                    <%= FundingWeb.html(d.get("title")) %>
                </a>
                <div style="font-size:13.5px; color:#495057;">
                    선택 옵션: <strong><%= FundingWeb.html(d.get("rewardName")) %></strong> &nbsp;|&nbsp; 수량: <strong><%= quantity %>개</strong>
                </div>
            </div>
            <div class="reserved-project-link">
                <a href="Detail.wa?id=<%= productId %>" style="display:inline-block; padding:8px 14px; background:#f8f9fa; border:1px solid #ced4da; border-radius:8px; font-size:12.5px; font-weight:700; color:#495057; text-decoration:none;">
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
            <% if ("PENDING".equals(paymentStatus)) { %>
                <form class="reserved-cancel" action="OrderProcess.wa" method="post">
                    <input type="hidden" name="mode" value="cancel">
                    <input type="hidden" name="csrf" value="<%= FundingWeb.csrf(session) %>">
                    <input type="hidden" name="order_id" value="<%= orderId %>">
                    <button type="submit">펀딩 신청 취소</button>
                </form>
            <% } %>
        </section>
    </div>
</main>

<% if (paid) { %>
    <div id="receiptPrintModal" class="modal-overlay reserved-modal">
        <div class="modal-box" role="dialog" aria-modal="true" aria-labelledby="reservedReceiptTitle" style="max-width:430px; padding:24px;">
            <button type="button" class="modal-close no-print" onclick="closeReceiptModal()" aria-label="닫기">&times;</button>
            <div class="receipt-paper-box">
                <div style="display:flex; justify-content:space-between; align-items:flex-start; gap:8px;">
                    <div>
                        <span class="reserved-muted-label">S-M-L ELECTRONIC RECEIPT</span>
                        <h3 id="reservedReceiptTitle" style="font-size:19px; margin:2px 0 0;">결제 내역</h3>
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
                <div class="reserved-muted-box reserved-receipt-total"><span>합계 금액</span><strong><%= amount %>원</strong></div>
                <div class="receipt-dashed-line"></div>
                <p class="reserved-muted-label">주문 결제 내역입니다. 결제사 매출전표는 이 화면에서 조회할 수 없습니다.</p>
            </div>
            <div class="reserved-modal-actions no-print">
                <button type="button" onclick="window.print()" class="btn-login" style="background:#212529;">🖨️ 인쇄 / PDF 저장</button>
                <button type="button" onclick="closeReceiptModal()" class="btn-login" style="background:#f1f3f5; color:#495057;">닫기</button>
            </div>
        </div>
    </div>

    <div id="deliveryTrackingModal" class="modal-overlay reserved-modal no-print">
        <div class="modal-box" role="dialog" aria-modal="true" aria-labelledby="reservedTrackingTitle" style="max-width:460px;">
            <button type="button" class="modal-close" onclick="closeTrackingModal()" aria-label="닫기">&times;</button>
            <h3 id="reservedTrackingTitle" class="reserved-dialog-title">🚚 실시간 리워드 배송 조회</h3>
            <div class="tracking-summary-banner">
                <div><strong>운송장 번호</strong><div>조회할 수 없음</div></div>
            </div>
            <div class="tracking-step-bar" style="font-size:11.5px; color:#868e96;">
                <div><div class="tracking-step-circle"><i class="fa-solid fa-box" aria-hidden="true"></i></div>상품인수</div>
                <div><div class="tracking-step-circle"><i class="fa-solid fa-truck-fast" aria-hidden="true"></i></div>상품이동중</div>
                <div><div class="tracking-step-circle"><i class="fa-solid fa-location-dot" aria-hidden="true"></i></div>배달지도착</div>
                <div><div class="tracking-step-circle"><i class="fa-solid fa-house-circle-check" aria-hidden="true"></i></div>배송완료</div>
            </div>
            <div class="reserved-muted-box reserved-tracking-unavailable">
                <div class="tracking-log-list"><div class="tracking-log-item">조회할 수 있는 배송 이력이 없습니다.</div></div>
            </div>
            <button type="button" onclick="closeTrackingModal()" class="btn-login" style="margin:0;">확인</button>
        </div>
    </div>
<script>
function openReceiptModal() {
    document.getElementById('receiptPrintModal').classList.add('active');
}
function closeReceiptModal() {
    document.getElementById('receiptPrintModal').classList.remove('active');
}
function openTrackingModal() {
    document.getElementById('deliveryTrackingModal').classList.add('active');
}
function closeTrackingModal() {
    document.getElementById('deliveryTrackingModal').classList.remove('active');
}
</script>
<% } %>
</body>
</html>
