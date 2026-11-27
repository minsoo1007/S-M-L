<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<!doctype html>
<html lang="ko">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>펀딩 신청 확인 - S-M-L</title>
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/wadiz_style.css?v=18">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/detail.css?v=funding1">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/notify.css?v=1">
</head>
<body>
<header>
    <div class="gnb-top">
        <div class="gnb-left">
            <a href="Main.wa" class="logo">S-M-L</a>
        </div>

        <div class="user-menu">
            <a href="Maker.wa" class="btn-maker">+ 프로젝트 만들기</a>
            <a href="Support.wa" class="btn-header">고객센터 🎧</a>
            <a href="Wish.wa" class="btn-wishlist">찜 목록 💖</a>
            <a href="Cart.wa" class="btn-wishlist">장바구니 🛒</a>
            <%@ include file="wadiz_notify.jsp" %>
            <a href="Main.wa" class="btn-admin">← 메인 스토어로</a>
        </div>
    </div>
</header>
<main class="container detail-container">
    <section class="panel funding-notice">
        <h1><%= wadiz.order.payment.FundingWeb.html(request.getAttribute("fundingError")) %></h1>
        <div class="funding-notice-actions">
            <a class="btn-maker" href="MyPage.wa?tab=orders">신청 내역 보기</a>
            <a class="btn-maker" href="Main.wa">메인페이지</a>
        </div>
    </section>
</main>
</body>
</html>
