<%@ page contentType="text/html; charset=UTF-8" import="java.util.Map,wadiz.order.payment.FundingWeb" %>
<% Map<?,?> d=(Map<?,?>)request.getAttribute("orderDetail"); if(d==null){response.sendError(404);return;} %>
<!doctype html><html lang="ko"><meta charset="utf-8"><title>펀딩 신청 상세</title><link rel="stylesheet" href="wadiz_style.css">
<main class="panel"><h1><%=FundingWeb.html(d.get("title"))%></h1>
<p><%=FundingWeb.status((String)d.get("paymentStatus"))%></p>
<p><%=FundingWeb.html(d.get("rewardName"))%> · <%=d.get("quantity")%>개 · <%=String.format("%,d",Long.parseLong((String)d.get("amount")))%>원</p>
<p>결제사 <%=FundingWeb.html(d.get("paymentMethod"))%></p><p>배송지 <%=FundingWeb.html(d.get("address"))%></p>
<% if("PENDING".equals(d.get("paymentStatus"))){ %><form action="OrderProcess.wa" method="post">
<input type="hidden" name="mode" value="cancel"><input type="hidden" name="csrf" value="<%=FundingWeb.csrf(session)%>">
<input type="hidden" name="order_id" value="<%=d.get("orderId")%>"><button>펀딩 신청 취소</button></form><% } %>
<a href="MyPage.wa?tab=orders">내 신청 내역</a></main></html>
