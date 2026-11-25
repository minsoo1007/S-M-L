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
    int successRank = 0;
    int listRank = 0;
    String sort = (String) request.getAttribute("sort");
    String rankLabel = "";
    String rankIcon = "";
    switch (sort == null ? "amount" : sort) {
        case "rate": rankLabel = "달성률"; rankIcon = "fa-chart-line"; break;
        case "closing": rankLabel = "마감 임박"; rankIcon = "fa-clock"; break;
        case "supporters": rankLabel = "서포터"; rankIcon = "fa-users"; break;
    }
%>
<div id="projectGrid" class="grid" data-count="<%= productList.size() %>">
    <% for (ProductDTO p : productList) {
        int barWidth = (int) Math.min(p.getAchievementRate(), 100);
        boolean isWished = wishedIds.contains(p.getId());
        boolean isSuccessful = "SUCCESS".equals(p.getFundingState());
        int rank = isSuccessful ? ++successRank : 0;
        int trendingRank = p.getTrendingRank();
        int position = ++listRank;
        boolean metricRanked = !rankLabel.isEmpty() && position <= 3;
        String cardTheme = "";
        if (isSuccessful) cardTheme = " project-success-card";
        else if (trendingRank > 0) cardTheme = " project-trending-card";
        else if (metricRanked) cardTheme = " project-metric-card project-metric--" + sort;
    %>
        <div class="card<%= cardTheme %>">
            <div class="thumb-box">
                <% if (rank >= 1 && rank <= 3) { %>
                    <span class="project-rank-badge project-rank-badge--<%= rank %>" title="최근 3일 성공 마감 프로젝트의 펀딩액 순위"><i class="fa-solid fa-medal" aria-hidden="true"></i> 마감 펀딩액 <%= rank %>위</span>
                <% } else if (trendingRank > 0) { %>
                    <span class="project-rank-badge project-trending-badge"><i class="fa-solid fa-fire" aria-hidden="true"></i> 급상승 <%= trendingRank %>위</span>
                <% } else if (metricRanked) { %>
                    <span class="project-rank-badge project-metric-badge"><i class="fa-solid <%= rankIcon %>" aria-hidden="true"></i> <%= rankLabel %> <%= position %>위</span>
                <% } %>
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

            <a href="Detail.wa?id=<%= p.getId() %>" class="card-body">
                <div class="maker-name"><%= p.getMaker() %> · <%= p.getCategory() %></div>
                <div class="card-title"><%= p.getTitle() %></div>

                <div class="card-stats">
                    <% if (trendingRank > 0) { %>
                        <div class="project-metric-note">최근 3일 펀딩 · 목표액의 <strong><%= nf.format(p.getRecentRateIncrease()) %>%</strong></div>
                    <% } else if ("supporters".equals(sort)) { %>
                        <div class="project-metric-note">서포터 <strong><%= nf.format(p.getSupporters()) %>명</strong></div>
                    <% } %>
                    <div class="progress-bar">
                        <div class="progress-fill" style="width: <%= barWidth %>%;"></div>
                    </div>
                    <div class="stat-details">
                        <div>
                            <span class="rate"><%= nf.format(p.getAchievementRate()) %>%</span>
                            <span class="amount"><%= nf.format(p.getTotalAmount()) %>원</span>
                        </div>
                        <span class="d-day<%= isSuccessful ? " project-success-status" : "" %>"><%= isSuccessful ? "성공 마감" : p.getRemainingDay() + "일 남음" %></span>
                    </div>
                </div>
            </a>
        </div>
    <% } %>
    <% if (productList.isEmpty()) { %>
        <p class="project-grid-empty">조건에 맞는 프로젝트가 없습니다.</p>
    <% } %>
</div>
