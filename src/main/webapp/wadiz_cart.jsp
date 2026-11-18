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
    <link rel="stylesheet" href="wadiz_style.css">
</head>
<body>
<header>
    <div class="inner" style="max-width:960px;">
        <a href="Main.wa" class="logo">S-M-L 장바구니</a>
        <div style="display:flex; gap:14px;">
            <a href="MyPage.wa" style="text-decoration:none; font-weight:700; color:#495057;">마이페이지</a>
            <a href="Main.wa" style="text-decoration:none; font-weight:700; color:#495057;">← 쇼핑 계속하기</a>
        </div>
    </div>
</header>

<div class="container" style="max-width:960px;">
    <h2 style="margin-bottom: 20px;">🛒 담은 리워드 장바구니 (<%= cartList.size() %>개)</h2>

    <% if (cartList.isEmpty()) { %>
        <div style="background:#fff; padding:50px; text-align:center; border-radius:12px; color:#868e96;">
            장바구니에 담긴 리워드가 없습니다.<br><br>
            <a href="Main.wa" style="color:#00c4c4; font-weight:800;">인기 프로젝트 보러가기 →</a>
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
            <div style="flex:1;">
                <div style="font-size:12px; color:#868e96;"><%= c[6] %></div>
                <h4 style="margin:4px 0;"><a href="Detail.wa?id=<%= prodId %>" style="color:#212529; text-decoration:none;"><%= c[5] %></a></h4>
                <div style="font-size:13.5px; color:#495057;">옵션: <strong><%= c[2] %></strong> (개당 <%= nf.format(unitPrice) %>원)</div>
            </div>

            <!-- 수량 수정 폼 -->
            <div style="display:flex; align-items:center; gap:6px;">
                <form action="Cart.wa" method="post" style="display:inline;">
                    <input type="hidden" name="mode" value="update">
                    <input type="hidden" name="cart_id" value="<%= cartId %>">
                    <input type="hidden" name="quantity" value="<%= Math.max(1, qty - 1) %>">
                    <button type="submit" class="qty-btn">-</button>
                </form>
                <span style="font-weight:800; width:28px; text-align:center;"><%= qty %></span>
                <form action="Cart.wa" method="post" style="display:inline;">
                    <input type="hidden" name="mode" value="update">
                    <input type="hidden" name="cart_id" value="<%= cartId %>">
                    <input type="hidden" name="quantity" value="<%= qty + 1 %>">
                    <button type="submit" class="qty-btn">+</button>
                </form>
            </div>

            <div style="width:120px; text-align:right; font-size:17px; font-weight:900; color:#00c4c4;">
                <%= nf.format(itemTotal) %>원
            </div>

            <form action="Cart.wa" method="post">
                <input type="hidden" name="mode" value="delete">
                <input type="hidden" name="cart_id" value="<%= cartId %>">
                <button type="submit" style="background:none; border:none; color:#e03131; cursor:pointer; font-weight:700;">삭제</button>
            </form>
        </div>
    <%  } %>

        <div class="summary-box">
            <div>
                <span style="font-size:14px; color:#868e96;">총 결제 예정 금액</span>
                <div style="font-size:26px; font-weight:900; color:#00c4c4;"><%= nf.format(totalSum) %>원</div>
            </div>
            <a href="OrderForm.wa?fromCart=1" class="btn-order">주문서 작성 및 결제하기 →</a>
        </div>
    <% } %>
</div>
<%@ include file="wadiz_footer.jsp" %>
</body>
</html>