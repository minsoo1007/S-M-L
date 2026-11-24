<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.text.NumberFormat, wadiz.product.dto.ProductDTO" %>
<%
    List<ProductDTO> wishList = (List<ProductDTO>) request.getAttribute("wishList");
    if (wishList == null) {
        response.sendRedirect("Wish.wa");
        return;
    }
    NumberFormat nf = NumberFormat.getInstance();
%>
<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>찜 목록 💖 - S-M-L</title>
    <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css" />
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/wadiz_style.css">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/member_mypage.css?v=4">
</head>
<body>
<header>
    <div class="inner wish-header-inner">
        <a href="Main.wa" class="logo">S-M-L 찜 목록 💖</a>
        <div class="wish-header-links">
            <a href="MyPage.wa" class="wish-header-link">마이페이지</a>
            <a href="Main.wa" class="wish-header-link">← 메인 스토어로</a>
        </div>
    </div>
</header>

<div class="container wish-container">
    <h2 class="wish-heading">💖 내가 찜한 관심 프로젝트</h2>
    <p class="wish-subtitle">총 <strong><%= wishList.size() %></strong>건의 프로젝트를 찜하셨습니다.</p>

    <% if (wishList.isEmpty()) { %>
        <div class="wish-empty-box">
            아직 찜한 프로젝트가 없습니다.<br>메인 페이지에서 마음에 드는 상품의 하트(❤️)를 눌러보세요!<br><br>
            <a href="Main.wa" class="wish-empty-link">프로젝트 둘러보러 가기 →</a>
        </div>
    <% } else { %>
        <div class="grid">
            <% for (ProductDTO p : wishList) { %>
                <div class="card">
                    <form action="Wish.wa" method="post">
                        <input type="hidden" name="mode" value="toggle">
                        <input type="hidden" name="product_id" value="<%= p.getId() %>">
                        <button type="submit" class="btn-remove" title="찜 해제">
                            <i class="fa-solid fa-heart"></i>
                        </button>
                    </form>
                    <a href="Detail.wa?id=<%= p.getId() %>" class="wish-card-link">
                        <img src="<%= p.getThumbnailUrl() %>" alt="<%= p.getTitle() %>">
                        <div class="card-body">
                            <div class="wish-card-meta"><%= p.getMaker() %> · <%= p.getCategory() %></div>
                            <div class="wish-card-title"><%= p.getTitle() %></div>
                            <div class="wish-card-stats">
                                <span class="wish-card-rate"><%= nf.format(p.getAchievementRate()) %>% 달성</span>
                                <span class="wish-card-dday"><%= p.getRemainingDay() %>일 남음</span>
                            </div>
                        </div>
                    </a>
                </div>
            <% } %>
        </div>
    <% } %>
</div>
<%@ include file="wadiz_footer.jsp" %>
</body>
</html>