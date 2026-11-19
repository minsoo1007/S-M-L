<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.text.NumberFormat, java.util.Collections, java.util.List, java.util.Set, wadiz.product.dto.ProductDTO" %>
<%
    List<ProductDTO> productList = (List<ProductDTO>) request.getAttribute("productList");
    if (productList == null) {
        response.sendError(HttpServletResponse.SC_NOT_FOUND);
        return;
    }
    Set<Integer> wishedIds = (Set<Integer>) request.getAttribute("wishedIds");
    if (wishedIds == null) wishedIds = Collections.emptySet();
    NumberFormat nf = NumberFormat.getInstance();
%>
<div id="projectGrid" class="grid" data-count="<%= productList.size() %>">
    <% for (ProductDTO p : productList) {
        int barWidth = (int) Math.min(p.getAchievementRate(), 100);
        boolean isWished = wishedIds.contains(p.getId());
    %>
        <div class="card">
            <div class="thumb-box">
                <span class="badge-type"><%= "PREORDER".equals(p.getProductType()) ? "프리오더" : "펀딩+" %></span>
                <button type="button" class="btn-wish <%= isWished ? "active" : "" %>" onclick="toggleWish(event, this, <%= p.getId() %>)">
                    <i class="<%= isWished ? "fa-solid" : "fa-regular" %> fa-heart"></i>
                </button>
                <a href="Detail.wa?id=<%= p.getId() %>">
                    <img src="<%= p.getThumbnailUrl() %>"
                         alt="<%= p.getTitle() %>"
                         loading="lazy"
                         decoding="async"
                         onerror="this.src='https://placehold.co/400x300/f1f3f5/adb5bd?text=No+Image';">
                </a>
            </div>

            <a href="Detail.wa?id=<%= p.getId() %>" class="card-body" style="text-decoration: none;">
                <div class="maker-name"><%= p.getMaker() %> · <%= p.getCategory() %></div>
                <div class="card-title"><%= p.getTitle() %></div>

                <div class="card-stats">
                    <div class="progress-bar">
                        <div class="progress-fill" style="width: <%= barWidth %>%;"></div>
                    </div>
                    <div class="stat-details">
                        <div>
                            <span class="rate"><%= nf.format(p.getAchievementRate()) %>%</span>
                            <span class="amount"><%= nf.format(p.getTotalAmount()) %>원</span>
                        </div>
                        <span class="d-day"><%= p.getRemainingDay() %>일 남음</span>
                    </div>
                </div>
            </a>
        </div>
    <% } %>
</div>
