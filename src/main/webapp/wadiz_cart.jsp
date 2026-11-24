<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.text.NumberFormat" %>
<%
    List<String[]> cartList = (List<String[]>) request.getAttribute("cartList");
    if (cartList == null) {
        response.sendRedirect("Cart.wa");
        return;
    }
    NumberFormat nf = NumberFormat.getInstance();
    long totalSum = 0;
%>
<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <title>장바구니 - S-M-L</title>
    <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css" />
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/wadiz_style.css">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/order_pages.css?v=1">
</head>
<body class="wadiz-cart-page">
<header>
    <div class="inner cart-shell-width">
        <a href="Main.wa" class="logo">S-M-L 장바구니</a>
        <div class="cart-header-links">
            <a href="MyPage.wa" class="cart-nav-link">마이페이지</a>
            <a href="Main.wa" class="cart-nav-link">← 쇼핑 계속하기</a>
        </div>
    </div>
</header>

<div class="container cart-shell-width">
    <h2 class="cart-title">🛒 담은 리워드 장바구니 (<%= cartList.size() %>개)</h2>

    <% if (cartList.isEmpty()) { %>
        <div class="cart-empty-state">
            장바구니에 담긴 리워드가 없습니다.<br><br>
            <a href="Main.wa" class="cart-empty-link">인기 프로젝트 보러가기 →</a>
        </div>
    <% } else { 
        for (String[] c : cartList) {
            int cartId = Integer.parseInt(c[0]);
            int prodId = Integer.parseInt(c[1]);
            int unitPrice = Integer.parseInt(c[3]);
            int qty = Integer.parseInt(c[4]);
            long itemTotal = (long) unitPrice * qty;
            totalSum += itemTotal;
    %>
        <div class="cart-card">
            <img src="<%= c[7] %>" alt="썸네일">
            <div class="cart-item-info">
                <div class="cart-maker"><%= c[6] %></div>
                <h4 class="cart-item-title"><a href="Detail.wa?id=<%= prodId %>" class="cart-item-link"><%= c[5] %></a></h4>
                <div class="cart-item-option">옵션: <strong><%= c[2] %></strong> (개당 <%= nf.format(unitPrice) %>원)</div>
            </div>

            <!-- 수량 수정 폼 -->
            <div class="cart-quantity-controls">
                <form action="Cart.wa" method="post" class="cart-quantity-form">
                    <input type="hidden" name="mode" value="update">
                    <input type="hidden" name="cart_id" value="<%= cartId %>">
                    <input type="hidden" name="quantity" value="<%= Math.max(1, qty - 1) %>">
                    <button type="submit" class="qty-btn">-</button>
                </form>
                <span class="cart-quantity-value"><%= qty %></span>
                <form action="Cart.wa" method="post" class="cart-quantity-form">
                    <input type="hidden" name="mode" value="update">
                    <input type="hidden" name="cart_id" value="<%= cartId %>">
                    <input type="hidden" name="quantity" value="<%= qty + 1 %>">
                    <button type="submit" class="qty-btn">+</button>
                </form>
            </div>

            <div class="cart-item-price">
                <%= nf.format(itemTotal) %>원
            </div>

            <form action="Cart.wa" method="post">
                <input type="hidden" name="mode" value="delete">
                <input type="hidden" name="cart_id" value="<%= cartId %>">
                <button type="submit" class="cart-remove-button">삭제</button>
            </form>
        </div>
    <%  } %>

        <div class="summary-box">
            <div>
                <span class="cart-total-label">총 결제 예정 금액</span>
                <div class="cart-total-amount"><%= nf.format(totalSum) %>원</div>
            </div>
            <a href="OrderForm.wa?fromCart=1" class="btn-order">주문서 작성 및 결제하기 →</a>
        </div>
    <% } %>
</div>
<%@ include file="wadiz_footer.jsp" %>
</body>
</html>
