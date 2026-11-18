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
<div class="noti-wrapper" id="smlNotiWrapper">
    <button type="button" class="noti-bell-btn" onclick="toggleSmlNotiDropdown(event)" title="실시간 알림 센터">
        🔔
        <% if (!notiItems.isEmpty()) { %>
            <span class="noti-count-badge" id="smlNotiBadge"><%= notiItems.size() %></span>
        <% } %>
    </button>

    <div class="noti-dropdown-box" id="smlNotiDropdown">
        <div class="noti-header">
            <span>🔔 실시간 알림 센터 (<%= notiItems.size() %>)</span>
            <button type="button" onclick="markAllNotiRead(event)" style="background:none; border:none; color:#00c4c4; font-size:11.5px; font-weight:800; cursor:pointer;">
                모두 읽음
            </button>
        </div>

        <div class="noti-list-scroll">
            <% if (notiItems.isEmpty()) { %>
                <div style="padding:36px 20px; text-align:center; color:#868e96; font-size:13px;">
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

        <div style="padding:10px; background:#f8f9fa; text-align:center; border-top:1px solid #e9ecef;">
            <a href="MyPage.wa" style="font-size:12px; font-weight:800; color:#495057; text-decoration:none;">마이페이지 전체 내역 보기 →</a>
        </div>
    </div>
</div>

<script>
function toggleSmlNotiDropdown(e) {
    e.stopPropagation();
    const box = document.getElementById('smlNotiDropdown');
    if (box) box.classList.toggle('active');
}

function markAllNotiRead(e) {
    e.stopPropagation();
    const badge = document.getElementById('smlNotiBadge');
    if (badge) badge.style.display = 'none';
}

document.addEventListener('click', (e) => {
    const wrap = document.getElementById('smlNotiWrapper');
    const box = document.getElementById('smlNotiDropdown');
    if (wrap && box && !wrap.contains(e.target)) {
        box.classList.remove('active');
    }
});
</script>
<% } %>