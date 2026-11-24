<%@ page contentType="text/html; charset=UTF-8"
         pageEncoding="UTF-8" %>
<%@ page import="java.util.List" %>

<%
    List<String> keywords =
        (List<String>) request.getAttribute("popularKeywords");
%>

<div class="popular-keyword-results">
    <% if (keywords != null && !keywords.isEmpty()) { %>
        <ol class="popular-keyword-rows">
            <% int rank = 1;
               for (String kw : keywords) { %>
                <li>
                    <button type="button" class="popular-keyword-option">
                        <span class="popular-rank"><%= rank++ %></span>
                        <span class="popular-term"><%= kw.replace("&", "&amp;")
                            .replace("<", "&lt;").replace(">", "&gt;") %></span>
                    </button>
                </li>
            <% } %>
        </ol>
    <% } else { %>
        <p class="popular-keyword-empty">아직 집계된 검색어가 없습니다.</p>
    <% } %>
</div>
