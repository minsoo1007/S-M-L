<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, wadiz.product.dao.ProductDAO" %>
<%
    Map<String, String> notiUserMap = (Map<String, String>) session.getAttribute("loginUser");
    String notiUserId = (String) session.getAttribute("user_id");
    String notiUserName = (String) session.getAttribute("user_name");
    String notiUserRole = (String) session.getAttribute("role");

    if (notiUserMap != null) {
        if (notiUserId == null) notiUserId = notiUserMap.get("userId") != null ? notiUserMap.get("userId") : notiUserMap.get("id");
        if (notiUserName == null) notiUserName = notiUserMap.get("name");
        if (notiUserRole == null) notiUserRole = notiUserMap.get("role");
    }

    boolean notiIsAdmin = "admin".equalsIgnoreCase(notiUserId) 
                       || "ADMIN".equalsIgnoreCase(notiUserRole) 
                       || "관리자".equals(notiUserName);

    List<String[]> notiItems = new ArrayList<String[]>();
    if (notiUserId != null && !notiUserId.isEmpty()) {
        ProductDAO notiDao = new ProductDAO();
        notiItems = notiDao.getUserNotifications(notiUserId, notiUserName, notiIsAdmin);
    }
%>
<% if (notiUserId != null && !notiUserId.isEmpty()) { %>
<div class="noti-wrapper" id="smlNotiWrapper" data-uid="<%= notiUserId %>">
    <button type="button" class="noti-bell-btn" data-noti-action="toggle" title="실시간 알림 센터">
        🔔
        <% if (!notiItems.isEmpty()) { %>
            <span class="noti-count-badge" id="smlNotiBadge"><%= notiItems.size() %></span>
        <% } %>
    </button>

    <div class="noti-dropdown-box" id="smlNotiDropdown">
        <div class="noti-header">
            <span>🔔 실시간 알림 센터 (<span id="smlNotiTitleCount"><%= notiItems.size() %></span>)</span>
            <div class="noti-actions">
                <button type="button" data-noti-action="read-all" class="noti-read-all">
                    모두 읽음
                </button>
                <button type="button" data-noti-action="clear-all" class="noti-clear-all">
                    전체삭제
                </button>
                <button type="button" data-noti-action="close" title="닫기" class="noti-close">
                    &times;
                </button>
            </div>
        </div>

        <div class="noti-list-scroll" id="smlNotiListBox">
            <% if (notiItems.isEmpty()) { %>
                <div class="noti-empty">
                    새로운 알림이 없습니다.
                </div>
            <% } else { 
                for (String[] n : notiItems) { %>
                <a href="<%= n[2] %>" class="noti-item-link">
                    <div class="noti-item-top">
                        <span class="noti-tag" style="background:<%= n[4] %>;"><%= n[0] %></span>
                        <span class="noti-time"><%= n[3] %></span>
                    </div>
                    <div class="noti-msg"><%= n[1] %></div>
                </a>
            <%  }
               } %>
        </div>

        <div class="noti-footer">
            <a href="MyPage.wa" class="noti-footer-link">마이페이지 전체 내역 보기 →</a>
        </div>
    </div>
</div>

<script src="<%= request.getContextPath() %>/js/wadiz_notify.js?v=1"></script>
<% } %>