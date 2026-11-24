<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.text.NumberFormat, wadiz.order.payment.FundingWeb" %>
<%
    request.setCharacterEncoding("UTF-8");

    Map<String, String> detail = (Map<String, String>) request.getAttribute("orderDetail");
    if (detail == null) {
        String oid = request.getParameter("order_id");
        if (oid != null && !oid.isEmpty()) {
            response.sendRedirect("OrderDetail.wa?order_id=" + oid);
        } else {
            response.sendRedirect("MyPage.wa");
        }
        return;
    }

    NumberFormat nf = NumberFormat.getInstance();
    int orderId = Integer.parseInt(detail.get("orderId"));
    int productId = Integer.parseInt(detail.get("productId"));
    long totalAmount = Long.parseLong(detail.get("amount"));
    int quantity = Integer.parseInt(detail.get("quantity"));
    long unitPrice = quantity > 0 ? (totalAmount / quantity) : totalAmount;

    // 영수증 매출전표용 공급가액 및 부가세(VAT 10%) 자동 산출
    long supplyPrice = Math.round(totalAmount / 1.1);
    long vatAmount = totalAmount - supplyPrice;

    String payStatus = detail.get("paymentStatus");
    boolean refunded = "REFUNDED".equals(detail.get("refundStatus"))
            || detail.get("completedRefundAt") != null;
    boolean isCanceled = refunded || "CANCELED".equalsIgnoreCase(payStatus);

    String approvalNo = "SML-2026-" + (100000 + orderId);
    String canceledMsg = request.getParameter("canceled");
%>
<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <title>주문·펀딩 상세 내역 (#<%= orderId %>) - S-M-L</title>
    <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css" />
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <link rel="stylesheet" href="wadiz_style.css?v=12">
<link rel="stylesheet" href="css/buyer_refund.css">
</head>
<body>

<header class="no-print">
    <div class="inner" style="max-width:860px;">
        <a href="Main.wa" class="logo">S-M-L 주문상세</a>
        <div style="display:flex; gap:14px; align-items:center;">
            <%@ include file="wadiz_notify.jsp" %>
            <a href="MyPage.wa" style="text-decoration:none; font-weight:700; color:#495057; font-size:14px;">← 마이페이지로 돌아가기</a>
        </div>
    </div>
</header>

<div class="container no-print" style="max-width:860px; margin-top:28px;">

    <% if ("1".equals(canceledMsg)) { %>
        <div class="alert-toast">✅ 해당 펀딩 주문이 정상적으로 결제 취소(환불 완료) 처리되었습니다.</div>
    <% } %>

    <!-- 상단 주문 번호 & 영수증/배송조회 액션 바 -->
    <div class="panel" style="display:flex; justify-content:space-between; align-items:center; flex-wrap:wrap; gap:14px;">
        <div>
            <div style="display:flex; align-items:center; gap:8px; margin-bottom:4px;">
                <span style="font-size:13px; font-weight:800; color:#868e96;">주문번호 #<%= orderId %></span>
                <% if (isCanceled) { %>
                    <span class="badge refund-complete">환불 완료</span>
                <% } else { %>
                    <span class="badge APPROVED">결제완료 · 리워드 준비중</span>
                <% } %>
            </div>
            <div style="font-size:18px; font-weight:900; color:#212529;">
                참여 일시: <%= detail.get("fundedAt") %>
            </div>
        </div>

        <!-- [신규] 전자 영수증(매출전표) & 실시간 배송조회 버튼 -->
        <div style="display:flex; gap:8px; flex-wrap:wrap;">
            <button type="button" onclick="openReceiptModal()" style="padding:10px 15px; background:#fff; color:#212529; border:1.5px solid #212529; border-radius:8px; font-size:13px; font-weight:800; cursor:pointer; display:flex; align-items:center; gap:6px;">
                🧾 전자 영수증(매출전표)
            </button>
            <% if (!isCanceled) { %>
                <button type="button" data-order-id="<%= orderId %>" onclick="openTrackingModal(this.dataset.orderId)" style="padding:10px 15px; background:#00c4c4; color:#fff; border:none; border-radius:8px; font-size:13px; font-weight:800; cursor:pointer; display:flex; align-items:center; gap:6px;">
                    🚚 실시간 배송 조회
                </button>
            <% } %>
        </div>
    </div>

    <!-- 1. 참여한 프로젝트 및 리워드 정보 -->
    <div class="panel">
        <h3>🎁 1. 펀딩 참여 프로젝트 및 리워드 옵션</h3>
        <div style="display:flex; gap:18px; align-items:center;">
            <img src="<%= detail.get("thumbnailUrl") %>" style="width:120px; height:90px; object-fit:cover; border-radius:10px; border:1px solid #e9ecef;" onerror="this.src='https://placehold.co/160x120/f1f3f5/adb5bd?text=S-M-L';">
            <div style="flex:1;">
                <div style="font-size:12px; font-weight:800; color:#00c4c4;"><%= detail.get("category") %> · <%= detail.get("maker") %></div>
                <a href="Detail.wa?id=<%= productId %>" style="font-size:17px; font-weight:800; color:#212529; text-decoration:none; display:block; margin:4px 0;">
                    <%= detail.get("title") %>
                </a>
                <div style="font-size:13.5px; color:#495057;">
                    선택 옵션: <strong><%= detail.get("rewardName") %></strong> &nbsp;|&nbsp; 수량: <strong><%= quantity %>개</strong>
                </div>
            </div>
            <div style="text-align:right;">
                <a href="Detail.wa?id=<%= productId %>" class="order-detail-link">
                    상세 페이지 보기 →
                </a>
            </div>
        </div>
    </div>

    <!-- 2. 결제 금액 및 배송지 상세 정보 (2열 그리드) -->
    <div style="display:grid; grid-template-columns:1fr 1fr; gap:20px;">
        
        <!-- 왼쪽: 결제 수단 및 금액 명세 -->
        <div class="panel">
            <h3>💳 2. 결제 수단 및 금액 명세</h3>
            <div class="receipt-kv-row">
                <span>결제 수단</span>
                <strong><%= detail.get("paymentMethod") %></strong>
            </div>
            <div class="receipt-kv-row">
                <span>승인 번호</span>
                <strong><%= approvalNo %></strong>
            </div>
            <div class="receipt-kv-row">
                <span>리워드 단가 × 수량</span>
                <span><%= nf.format(unitPrice) %>원 × <%= quantity %>개</span>
            </div>
            <div class="receipt-kv-row">
                <span>공급가액 / 부가세(VAT)</span>
                <span><%= nf.format(supplyPrice) %>원 / <%= nf.format(vatAmount) %>원</span>
            </div>
            <div class="receipt-kv-row">
                <span>배송비</span>
                <strong style="color:#00c4c4;">무료배송 (0원)</strong>
            </div>
            <div style="border-top:1px dashed #ced4da; margin-top:12px; padding-top:12px; display:flex; justify-content:space-between; align-items:center;">
                <span style="font-size:14.5px; font-weight:900; color:#212529;">총 결제 금액</span>
                <span style="font-size:22px; font-weight:900; <%= isCanceled ? "color:#adb5bd; text-decoration:line-through;" : "color:#00c4c4;" %>">
                    <%= nf.format(totalAmount) %>원
                </span>
            </div>
        </div>

        <!-- 오른쪽: 수령인 및 배송지 정보 -->
        <div class="panel" style="display:flex; flex-direction:column; justify-content:space-between;">
            <div>
                <h3>🚚 3. 리워드 수령인 및 배송지</h3>
                <div class="receipt-kv-row">
                    <span>수령인 성함</span>
                    <strong><%= detail.get("receiverName") %></strong>
                </div>
                <div class="receipt-kv-row">
                    <span>연락처</span>
                    <strong><%= detail.get("receiverPhone") %></strong>
                </div>
                <div class="receipt-kv-row">
                    <span>운송장 번호</span>
                    <strong style="color:#1971c2;"><a href="#deliveryTrackingModal" data-order-id="<%= orderId %>" onclick="openTrackingModal(this.dataset.orderId); return false;" id="detailTrackingNumber">배송 조회</a></strong>
                </div>
                <div style="margin-top:10px; padding:12px; background:#f8f9fa; border-radius:8px; font-size:13px; color:#495057; line-height:1.5;">
                    <div style="font-size:11.5px; color:#868e96; font-weight:700; margin-bottom:2px;">배송지 주소 및 요청사항</div>
                    <%= detail.get("address") %>
                </div>
            </div>

            <%
            String refundState = refunded ? "REFUNDED" : (String)detail.get("refundStatus");
            String projectState = (String)detail.get("projectStatus");
            boolean fundingOpen = "OPEN".equals(detail.get("fundingState"));
            boolean requestable = !refunded && "SUCCESS".equals(detail.get("paymentStatus"))
                    && (fundingOpen || "SUCCESS".equals(detail.get("fundingState"))) && projectState != null
                    && !"CANCELED".equals(projectState) && !"CANCEL_REQ".equals(projectState)
                    && (refundState == null || "REJECTED".equals(refundState) || "CANCELED".equals(refundState));
            %>
            <div id="buyer-refund" class="buyer-refund-action">
            <% if ("REFUNDED".equals(refundState)) { %>
                <span style="font-size:16px; font-weight:700; color:#fa5252;">환불 완료</span>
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
                        <label>사유 구분
                        <select name="category" required>
                            <option value="">선택해 주세요</option>
                            <option value="CHANGE_OF_MIND">단순 변심</option>
                            <option value="SELLER_FAULT">판매자 귀책</option>
                        </select>
                    </label>
                    <label>환불 사유
                        <textarea name="reason" rows="4" maxlength="1000" required></textarea>
                    </label>
                    <div class="refund-buttons">
                        <button type="button" class="order-detail-link" onclick="this.closest('dialog').close()">취소</button>
                        <button type="submit" class="order-detail-link refund-submit">환불 신청</button>
                    </div>
                </form>
            </dialog>
            <% } %>
        </div>

    </div>
</div>

<!-- =========================================================================
     [모달 1] 전자 영수증 (신용카드/간편결제 매출전표) 발급 및 인쇄 모달
     ========================================================================= -->
<div id="receiptPrintModal" class="modal-overlay">
    <div class="modal-box" style="max-width:430px; padding:24px;">
        <button type="button" class="modal-close no-print" onclick="closeReceiptModal()">&times;</button>

        <div class="receipt-paper-box">
            <div style="display:flex; justify-content:space-between; align-items:flex-start; margin-bottom:10px;">
                <div>
                    <div style="font-size:11px; font-weight:800; color:#868e96;">S-M-L ELECTRONIC RECEIPT</div>
                    <h3 style="font-size:19px; font-weight:900; color:#212529; margin:2px 0 0;">전자 영수증 (매출전표)</h3>
                </div>
                <span class="receipt-stamp-badge"><%= isCanceled ? "승인취소" : "정상승인" %></span>
            </div>

            <div class="receipt-dashed-line"></div>

            <div class="receipt-kv-row"><span>주문번호</span><strong>#<%= orderId %></strong></div>
            <div class="receipt-kv-row"><span>승인번호</span><strong><%= approvalNo %></strong></div>
            <div class="receipt-kv-row"><span>거래일시</span><span><%= detail.get("fundedAt") %></span></div>
            <div class="receipt-kv-row"><span>결제수단</span><strong><%= detail.get("paymentMethod") %></strong></div>
            <div class="receipt-kv-row"><span>구매자(수령인)</span><span><%= detail.get("receiverName") %></span></div>

            <div class="receipt-dashed-line"></div>

            <div style="margin-bottom:10px;">
                <div style="font-size:11.5px; color:#868e96; font-weight:700;">품목명 (프로젝트 및 리워드)</div>
                <div style="font-size:13px; font-weight:800; color:#212529; margin-top:2px;"><%= detail.get("title") %></div>
                <div style="font-size:12px; color:#495057;">옵션: <%= detail.get("rewardName") %> (<%= quantity %>개)</div>
            </div>

            <div class="receipt-dashed-line"></div>

            <div class="receipt-kv-row"><span>공급가액</span><span><%= nf.format(supplyPrice) %>원</span></div>
            <div class="receipt-kv-row"><span>부가세액 (VAT 10%)</span><span><%= nf.format(vatAmount) %>원</span></div>
            <div class="receipt-kv-row"><span>봉사료 / 배송비</span><span>0원</span></div>

            <div style="background:#f8f9fa; padding:12px 14px; border-radius:8px; margin:12px 0; display:flex; justify-content:space-between; align-items:center;">
                <strong style="font-size:14px;">합계 금액</strong>
                <strong style="font-size:20px; color:#00c4c4;"><%= nf.format(totalAmount) %>원</strong>
            </div>

            <div class="receipt-dashed-line"></div>

            <div style="font-size:11.5px; color:#868e96; line-height:1.55;">
                <strong>[가맹점 정보]</strong> S-M-L(주) &nbsp;|&nbsp; 대표자: 김재민<br>
                사업자등록번호: 258-87-01370 &nbsp;|&nbsp; TEL: 1661-9056<br>
                소재지: 경기도 수원시 영통구 월드컵로 (S-M-L 디지털 캠퍼스)<br>
                * 본 영수증은 부가가치세법 제32조에 의거 발행된 전자 매출전표입니다.
            </div>
        </div>

        <div class="no-print" style="display:grid; grid-template-columns:1fr 1fr; gap:8px; margin-top:16px;">
            <button type="button" onclick="window.print()" class="btn-login" style="margin:0; padding:12px; font-size:13.5px; background:#212529;">
                🖨️ 인쇄 / PDF 저장
            </button>
            <button type="button" onclick="closeReceiptModal()" class="btn-login" style="margin:0; padding:12px; font-size:13.5px; background:#f1f3f5; color:#495057;">
                닫기
            </button>
        </div>
    </div>
</div>

<!-- =========================================================================
     [모달 2] 스마트 택배 실시간 배송 위치 조회 모달
     ========================================================================= -->
<div id="deliveryTrackingModal" class="modal-overlay no-print">
    <div class="modal-box" style="max-width:460px;">
        <button type="button" class="modal-close" onclick="closeTrackingModal()">&times;</button>
        <h3 style="font-size:18px; font-weight:900; margin-bottom:14px;">🚚 실시간 리워드 배송 조회</h3>

        <div class="tracking-summary-banner">
            <div>
                <div style="font-size:11.5px; color:#00c4c4; font-weight:800;">운송장 번호</div>
                <div style="font-size:18px; font-weight:900; margin-top:2px;"><span data-number></span></div>
            </div>
            <div style="text-align:right;">
                <span style="background:rgba(255,255,255,0.18); padding:5px 10px; border-radius:20px; font-size:12px; font-weight:800;">
                    <span data-status></span>
                </span>
            </div>
        </div>

        <!-- 4단계 배송 스텝 아이콘 -->
        <div class="tracking-step-bar">
            <div class="tracking-step-item">
                <div class="tracking-step-circle"><i class="fa-solid fa-box"></i></div>
                <div style="font-size:11.5px; font-weight:800; color:#212529;">상품인수</div>
            </div>
            <div class="tracking-step-item">
                <div class="tracking-step-circle"><i class="fa-solid fa-truck-fast"></i></div>
                <div style="font-size:11.5px; font-weight:800; color:#00c4c4;">상품이동중</div>
            </div>
            <div class="tracking-step-item">
                <div class="tracking-step-circle"><i class="fa-solid fa-location-dot"></i></div>
                <div style="font-size:11.5px; font-weight:700; color:#adb5bd;">배달지도착</div>
            </div>
            <div class="tracking-step-item">
                <div class="tracking-step-circle"><i class="fa-solid fa-house-circle-check"></i></div>
                <div style="font-size:11.5px; font-weight:700; color:#adb5bd;">배송완료</div>
            </div>
        </div>

        <!-- 시간대별 물류 이동 로그 -->
        <div style="background:#f8f9fa; border:1px solid #e9ecef; border-radius:12px; padding:16px 18px; margin-bottom:16px;">
            <div class="tracking-log-list"></div>
        </div>

        <button type="button" onclick="closeTrackingModal()" class="btn-login" style="margin:0;">확인</button>
    </div>
</div>

<%@ include file="wadiz_footer.jsp" %>

<script src="wadiz_delivery.js"></script>
<script>
function openReceiptModal() {
    document.getElementById('receiptPrintModal').classList.add('active');
}
function closeReceiptModal() {
    document.getElementById('receiptPrintModal').classList.remove('active');
}
function closeTrackingModal() {
    document.getElementById('deliveryTrackingModal').classList.remove('active');
}
</script>
</body>
</html>
