<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.text.NumberFormat, java.util.List, java.util.Objects, wadiz.product.dto.ProjectRankingDTO" %>
<%
    List<ProjectRankingDTO> entries = (List<ProjectRankingDTO>) request.getAttribute("rankingEntries");
    if (entries == null) {
        response.sendError(HttpServletResponse.SC_NOT_FOUND);
        return;
    }
    String metric = (String) request.getAttribute("rankingMetric");
    String rankingTime = (String) request.getAttribute("rankingTime");
    String emptyMessage = "views".equals(metric)
        ? "집계된 조회 기록이 없습니다."
        : "표시할 프로젝트가 없습니다.";
    NumberFormat numberFormat = NumberFormat.getIntegerInstance();
%>
<div class="ranking-result" data-ranking-metric="<%= metric %>" data-ranking-time="<%= rankingTime %>">
    <% if (entries.isEmpty()) { %>
        <p class="ranking-empty"><%= rankingTime.isEmpty() ? "랭킹을 불러오지 못했습니다." : emptyMessage %></p>
    <% } %>
    <% for (int i = 0; i < entries.size(); i++) {
        ProjectRankingDTO entry = entries.get(i);
        String title = Objects.toString(entry.getTitle(), "").replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;");
        String value = numberFormat.format(entry.getValue());
    %>
        <a href="Detail.wa?id=<%= entry.getProductId() %>" class="rank-item" data-product-id="<%= entry.getProductId() %>">
            <span class="rank-num"><%= i + 1 %></span>
            <div class="rank-info">
                <div class="rank-title"><%= title %></div>
                <div class="rank-meta"><%= "views".equals(metric) ? "조회 " + value + "회" : value + "% 달성" %></div>
            </div>
        </a>
    <% } %>
</div>
