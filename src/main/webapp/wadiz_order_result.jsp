<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.text.NumberFormat" %>
<%
    Map<String, String> orderDetail = (Map<String, String>) request.getAttribute("orderDetail");
    String status = request.getParameter("status") != null ? request.getParameter("status") : "SUCCESS";
    NumberFormat nf = NumberFormat.getInstance();
%>
<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <title>결제 결과 안내 - S-M-L</title>
    <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css" />
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/wadiz_style.css">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/order_pages.css?v=1">
</head>
<body class="auth-page-body wadiz-order-result-page">
<div class="result-card">
    <% if ("SUCCESS".equals(status)) { %>
        <div class="order-result-icon">🎉</div>
        <h2 class="order-result-success-title">펀딩 신청이 완료되었습니다!</h2>
        <p class="order-result-message">서포터님의 소중한 응원으로 메이커의 프로젝트가 한 걸음 더 가까워졌습니다.</p>

        <% if (orderDetail != null) { %>
            <div class="order-result-summary">
                <div><strong>주문 번호:</strong> #<%= orderDetail.get("orderId") %></div>
                <div><strong>프로젝트:</strong> <%= orderDetail.get("title") %></div>
                <div><strong>결제 금액:</strong> <span class="order-result-amount"><%= nf.format(Long.parseLong(orderDetail.get("amount"))) %>원</span></div>
            </div>
            <div class="btn-group">
                <a href="OrderDetail.wa?order_id=<%= orderDetail.get("orderId") %>" class="btn btn-primary">내 펀딩 상세 내역 보기</a>
                <a href="MyPage.wa" class="btn btn-outline">마이페이지</a>
            </div>
        <% } %>
    <% } else { %>
        <div class="order-result-icon">⚠️</div>
        <h2 class="order-result-error-title">결제수단 재확인이 필요합니다</h2>
        <p class="order-result-message">카드 한도 초과 또는 인증 오류로 결제가 정상 처리되지 않았습니다.<br>결제수단을 확인하신 후 다시 시도해 주세요.</p>

        <div class="btn-group">
            <% if (orderDetail != null) { %>
                <a href="OrderForm.wa?id=<%= orderDetail.get("productId") %>&amount=<%= orderDetail.get("amount") %>" class="btn btn-primary order-result-retry-button">🔄 주문서로 돌아가 결제 재시도</a>
            <% } else { %>
                <a href="#" data-order-result-action="back" class="btn btn-primary order-result-retry-button">🔄 결제 재시도</a>
            <% } %>
            <a href="Main.wa" class="btn btn-outline">메인으로</a>
        </div>
    <% } %>
</div>
<%@ include file="wadiz_footer.jsp" %>
<script src="<%= request.getContextPath() %>/js/wadiz_order_result.js?v=1"></script>
</body>
</html>