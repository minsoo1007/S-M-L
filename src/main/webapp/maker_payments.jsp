	<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" import="java.util.*,wadiz.order.payment.FundingWeb" %>
	<%!
	private String safe(Object value) {
	    if (value==null) return "—";
	    return value.toString().replace("&","&amp;").replace("<","&lt;").replace(">","&gt;").replace("\"","&quot;");
	}
	private String won(Object n) { return n==null?"미정":String.format(Locale.KOREA,"%,d원",n); }
	%>
	<% if (request.getAttribute("paymentRows") == null) { response.sendRedirect("MyPage.wa?tab=projects"); return; } %>
	<%
	Map<String,String> labels=Map.ofEntries(Map.entry("SUCCESS","결제 완료"),Map.entry("PENDING","결제 대기"),Map.entry("READY","결제 대기"),Map.entry("SCHEDULED","결제 대기"),Map.entry("PROCESSING","결제 처리 중"),Map.entry("FAIL","결제 실패"),Map.entry("FUNDING_FAILED","펀딩 미달"),Map.entry("REFUNDED","환불 완료"),Map.entry("CANCELED","결제 취소"),Map.entry("CANCELLED","결제 취소"),Map.entry("CANCEL","결제 취소"));
	Map<String,String> refunds=Map.of("PENDING","신청 접수","APPROVED","승인 · 환급 대기","REJECTED","반려","CANCELED","신청 취소","REFUNDED","환불 완료");
	List<java.util.Map<String,Object>> rows=(List<java.util.Map<String,Object>>)request.getAttribute("paymentRows");
	Set<Object> paidOrders = new HashSet<>();
	long paidTotal = 0, pendingTotal = 0;
	int pendingCount = 0, unpriced = 0;
	for (Map<String,Object> row : rows) {
	    if ("SUCCESS".equals(row.get("payment_status")) && paidOrders.add(row.get("order_id")))
	        paidTotal += ((Number)row.get("amount")).longValue();
	    if ("PENDING".equals(row.get("status"))) {
	        pendingCount++;
	        if (row.get("refund_amount") == null) unpriced++;
	        else pendingTotal += ((Number)row.get("refund_amount")).longValue();
	    }
	}
	%>
	<div class="pay-view">
	<div class="mk-sec-title"><i class="fa-solid fa-credit-card pay-view-title-icon"></i> 결제 / 환불</div>
	<div class="pay-metrics">
	    <div class="mk-card pay-metric"><small>결제 완료 주문 금액</small><strong><%=won(paidTotal)%></strong></div>
	    <div class="mk-card pay-metric"><small>승인 대기 요청</small><strong class="fee"><%=pendingCount%>건</strong></div>
	    <div class="mk-card pay-metric"><small>승인 대기 환불액<%=unpriced>0?" (금액 미정 "+unpriced+"건 제외)":""%></small><strong class="refund"><%=won(pendingTotal)%></strong></div>
	</div>
	<div class="mk-card"><h3>주문별 환불 승인 및 명세서</h3>
	<div class="scroll"><table class="mk-table">
	<thead><tr><th>주문번호</th><th>리워드 / 수량</th><th class="amount">결제 금액</th><th class="amount">환불 수수료</th><th class="amount">구매자 환불액</th><th>상태</th><th>승인 · 명세서</th></tr></thead><tbody>
	<% if(rows.isEmpty()){ %><tr><td colspan="7">아직 주문 내역이 없습니다.</td></tr><% }
	for(Map<String,Object> r:rows){
	    String type=String.valueOf(r.get("refund_type"));
	    String rfStatus=String.valueOf(r.get("status"));
	    boolean hasRefund=r.get("refund_id")!=null;
	    boolean pending="PENDING".equals(rfStatus);
	    boolean approve=pending && "SUCCESS".equals(r.get("payment_status"));
	    boolean canDirectRefund="SUCCESS".equals(r.get("payment_status"))
	            && (!hasRefund || "REJECTED".equals(rfStatus) || "CANCELED".equals(rfStatus));
	    String payment=labels.getOrDefault(String.valueOf(r.get("payment_status")),"확인 필요");
	    String status=hasRefund ? (r.get("refunded_at")!=null?"환불 완료":refunds.getOrDefault(rfStatus,"확인 필요")) : payment;
	    long amount=((Number)r.get("amount")).longValue();
	    String fee="—", payer="";
	    if ("CHANGE_OF_MIND".equals(type)||"PROJECT_CANCEL".equals(type)){
	        fee=won(amount/5); payer="PROJECT_CANCEL".equals(type)?"판매자 부담":"구매자 부담";
	    } else if ("SELLER_FAULT".equals(type)||"MAKER_DIRECT".equals(type)||"ADMIN_ANOMALY".equals(type)) {
	        fee=won(0L);
	    } else if (hasRefund) {
	        fee="미정";
	    }
	    String id="pay-"+r.get("order_id")+"-"+r.get("refund_id");
	    String[] parsedReason = hasRefund
	            ? FundingWeb.parseReason(r.get("reason") == null ? "" : r.get("reason").toString())
	            : new String[]{"", ""};
	%>
	<tr><td>#<%=r.get("order_id")%></td><td><strong><%=safe(r.get("reward_name"))%></strong><small>수량 <%=r.get("quantity")%>개</small></td>
	<td class="amount"><%=won(amount)%></td><td class="amount fee"><%=fee%><small><%=payer%></small></td><td class="amount refund"><%=hasRefund?won(r.get("refund_amount")):"—"%></td>
	<td><span class="pill <%=pending?"waiting":"SUCCESS".equals(r.get("payment_status")) && !hasRefund?"done":""%>"><%=status%></span></td>
	<td><div class="actions">
	<% if(approve){ %><button type="button" class="approve" data-payment-action="open" data-payment-dialog="<%=safe(id)%>-approve">환불 승인</button><% } %>
	<% if(canDirectRefund){ %><button type="button" class="approve" data-payment-action="open" data-payment-dialog="<%=safe(id)%>-direct">직권 환불</button><% } %>
	<button type="button" data-payment-action="open" data-payment-dialog="<%=safe(id)%>">명세서</button></div>
	
	<dialog id="<%=id%>" aria-label="결제 명세서"><h3>결제 명세서 · 주문 #<%=r.get("order_id")%></h3>
	<dl><dt>리워드</dt><dd><%=safe(r.get("reward_name"))%> × <%=r.get("quantity")%></dd>
	<dt>결제 상태</dt><dd><%=payment%></dd><dt>결제일</dt><dd><%=safe(r.get("paid_at"))%></dd>
	<dt>결제 금액</dt><dd><%=won(amount)%></dd>
	<% if(hasRefund){ %>
	<dt>환불 주체</dt><dd><%=safe(FundingWeb.refundTypeLabel(type))%></dd>
	<dt>환불 신청</dt><dd>#<%=r.get("refund_id")%> · <%=status%></dd>
	<dt>사유 유형</dt><dd><%=safe(parsedReason[0])%></dd>
	<% if(!parsedReason[1].isEmpty()){ %><dt>상세 사유</dt><dd><%=safe(parsedReason[1])%></dd><% } %>
	<dt>환불 수수료</dt><dd><%=fee%> <%=payer%></dd><dt>환불액</dt><dd><%=won(r.get("refund_amount"))%></dd>
	<% } %></dl>
	<form method="dialog" class="foot"><button>닫기</button></form></dialog>
	
	<% if(approve){ %>
	<dialog id="<%=id%>-approve" aria-label="환불 승인 확인"><h3>환불 승인 · 주문 #<%=r.get("order_id")%></h3>
	<dl><dt>사유 유형</dt><dd><%=safe(parsedReason[0])%></dd>
	<% if(!parsedReason[1].isEmpty()){ %><dt>상세 사유</dt><dd><%=safe(parsedReason[1])%></dd><% } %>
	<dt>결제 금액</dt><dd><%=won(amount)%></dd><dt>환불액</dt><dd><%=won(r.get("refund_amount"))%></dd></dl>
	<form method="post" action="MakerManage.wa?id=<%=request.getAttribute("projectId")%>&amp;tab=payments">
	<input type="hidden" name="token" value="<%=safe(session.getAttribute("refundToken"))%>"><input type="hidden" name="refundId" value="<%=r.get("refund_id")%>">
	<% if("USER".equals(type)){ %><label>환불 사유 구분 <select name="category" required><option value="">선택</option><option value="CHANGE_OF_MIND">구매자 단순 변심 · <%=won(amount-amount/5)%> 환불</option><option value="SELLER_FAULT">판매자 귀책 · <%=won(amount)%> 환불</option></select></label><% } %>
	<div class="foot"><button type="button" data-payment-action="close">취소</button><button class="approve" type="submit">승인 확정</button></div>
	</form></dialog>
	<% } %>
	
	<% if(canDirectRefund){ %>
	<dialog id="<%=id%>-direct" aria-label="판매자 직권 환불"><h3>판매자 직권 환불 · 주문 #<%=r.get("order_id")%></h3>
	<dl><dt>리워드</dt><dd><%=safe(r.get("reward_name"))%> × <%=r.get("quantity")%></dd>
	<dt>전액 환불 금액</dt><dd><%=won(amount)%></dd></dl>
	<form method="post" action="MakerManage.wa?id=<%=request.getAttribute("projectId")%>&amp;tab=payments">
	<input type="hidden" name="actionMode" value="makerRefund">
	<input type="hidden" name="token" value="<%=safe(session.getAttribute("refundToken"))%>">
	<input type="hidden" name="orderId" value="<%=r.get("order_id")%>">
	<label>판매자 환불 사유 유형
	    <select name="reasonCategory" required>
	        <option value="">사유 유형을 선택해 주세요</option>
	        <option value="재고 소진 / 제작 불가">재고 소진 / 제작 불가</option>
	        <option value="생산·배송 일정 지연">생산·배송 일정 지연</option>
	        <option value="배송 불가 지역 / 택배 분실">배송 불가 지역 / 택배 분실</option>
	        <option value="구매자 협의 환불">구매자 협의 환불</option>
	        <option value="기타 (직접 입력)">기타 (직접 입력)</option>
	    </select>
	</label>
	<label>상세 사유 (구매자 전표 표시 · 필수)
	    <textarea name="reasonDetail" rows="3" maxlength="900" placeholder="구매자에게 안내될 환불 사유를 입력해 주세요." required></textarea>
	</label>
	<div class="foot"><button type="button" data-payment-action="close">취소</button><button class="approve" type="submit">직권 환불 확정</button></div>
	</form></dialog>
	<% } %>
	</td></tr><% } %>
	</tbody></table></div></div>
	<details class="mk-card"><summary>환불 수수료 안내</summary><p>펀딩 성공 후 구매자의 단순 변심은 결제액의 20%를 차감합니다. 판매자 귀책이나 판매자 직권 환불이면 구매자는 전액을 환불받습니다. 프로젝트 취소 시 구매자는 전액을 환불받고 판매자가 20%를 부담합니다.</p></details>
	</div>
	<script src="<%= request.getContextPath() %>/js/maker_payments.js?v=1"></script>