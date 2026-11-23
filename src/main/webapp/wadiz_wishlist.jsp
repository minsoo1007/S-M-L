<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.text.NumberFormat, wadiz.product.dto.ProductDTO" %>
<%
    // Controller(WadizWishAction)를 거치지 않고 직접 접속한 경우 Wish.wa로 이동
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
    <link rel="stylesheet" href="wadiz_style.css">
</head>
<body>
<header>
    <div class="inner" style="max-width:1100px;">
        <a href="Main.wa" class="logo">S-M-L 찜 목록 💖</a>
        <div style="display:flex; gap:14px;">
            <a href="MyPage.wa" style="text-decoration:none; font-weight:700; color:#495057;">마이페이지</a>
            <a href="Main.wa" style="text-decoration:none; font-weight:700; color:#495057;">← 메인 스토어로</a>
        </div>
    </div>
</header>

<div class="container" style="max-width:1100px;">
    <h2 style="margin-bottom: 8px;">💖 내가 찜한 관심 프로젝트</h2>
    <p style="color:#868e96; font-size:14px; margin-bottom:24px;">총 <strong><%= wishList.size() %></strong>건의 프로젝트를 찜하셨습니다.</p>

    <% if (wishList.isEmpty()) { %>
        <div style="background:#fff; padding:50px; text-align:center; border-radius:12px; color:#868e96;">
            아직 찜한 프로젝트가 없습니다.<br>메인 페이지에서 마음에 드는 상품의 하트(❤️)를 눌러보세요!<br><br>
            <a href="Main.wa" style="color:#00c4c4; font-weight:800; text-decoration:none;">프로젝트 둘러보러 가기 →</a>
        </div>
    <% } else { %>
        <div class="grid">
            <% for (ProductDTO p : wishList) { %>
                <div class="card">
                    <!-- 하트 다시 누르면 찜 해제 -->
                    <form action="Wish.wa" method="post">
                        <input type="hidden" name="mode" value="toggle">
                        <input type="hidden" name="product_id" value="<%= p.getId() %>">
                        <button type="submit" class="btn-remove" title="찜 해제">
                            <i class="fa-solid fa-heart"></i>
                        </button>
                    </form>
                    <a href="Detail.wa?id=<%= p.getId() %>" style="text-decoration:none; color:inherit;">
                        <img src="<%= p.getThumbnailUrl() %>" alt="<%= p.getTitle() %>">
                        <div class="card-body">
                            <div style="font-size:12px; color:#868e96;"><%= p.getMaker() %> · <%= p.getCategory() %></div>
                            <div style="font-weight:700; font-size:14.5px; margin:6px 0; height:40px; overflow:hidden;"><%= p.getTitle() %></div>
                            <div style="display:flex; justify-content:space-between; align-items:center; margin-top:8px;">
                                <span style="color:#00c4c4; font-weight:800; font-size:15px;"><%= nf.format(p.getAchievementRate()) %>% 달성</span>
                                <span style="font-size:12px; color:#e03131; font-weight:700;"><%= p.getRemainingDay() %>일 남음</span>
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