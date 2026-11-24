<%@ page contentType="text/html; charset=UTF-8" %>
<!doctype html><html lang="ko"><meta charset="utf-8"><title>펀딩 신청 확인</title>
<p id="status">결제수단 등록을 확인하고 있습니다.</p><a href="MyPage.wa?tab=orders">내 신청 내역</a>
<form method="post" action="OrderProcess.wa"></form>
<script src="<%= request.getContextPath() %>/js/wadiz_billing_return.js?v=1"></script></html>
