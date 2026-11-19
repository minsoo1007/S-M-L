<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, java.text.NumberFormat, wadiz.product.dto.ProductDTO, wadiz.order.payment.*" %>
<%
FundingDraft draft=(FundingDraft)request.getAttribute("fundingDraft");
if(draft==null){response.sendRedirect("Main.wa");return;}
Map<Integer,ProductDTO> products=(Map<Integer,ProductDTO>)request.getAttribute("fundingProducts");
Map<String,String> user=(Map<String,String>)request.getAttribute("userInfo");
if(user==null)user=new HashMap<String,String>();
PortOne api=new PortOne(application);
NumberFormat nf=NumberFormat.getInstance();
%>
<!DOCTYPE html><html lang="ko"><head><meta charset="UTF-8"><title>펀딩 결제 예약</title>
<link rel="stylesheet" href="wadiz_style.css">
<script src="https://cdn.portone.io/v2/browser-sdk.js"></script>
<script src="https://t1.daumcdn.net/mapjsapi/bundle/postcode/prod/postcode.v2.js"></script>
<style>body{background:#f5f7f8;font-family:sans-serif;color:#212529}.funding-wrap{max-width:820px;margin:36px auto;padding:20px}.funding-card{background:white;border:1px solid #e9ecef;border-radius:12px;padding:24px;margin:16px 0}.funding-card input{display:block;box-sizing:border-box;width:100%;padding:12px;margin:8px 0 16px;border:1px solid #ced4da;border-radius:6px}.funding-card input[type=checkbox]{display:inline;width:auto}.funding-wrap button{padding:12px 20px;cursor:pointer;border:0;border-radius:6px}.funding-primary{background:#00a8a8;color:white;font-size:17px;width:100%}.funding-line{padding:12px 0;border-bottom:1px solid #eee}.funding-note{color:#586069;line-height:1.7}button:disabled{opacity:.5}</style></head><body>
<main class="funding-wrap"><a href="Main.wa">S-M-L 홈</a> · <a href="MyPage.wa?tab=orders">내 신청 내역</a>
<h1>펀딩 결제 예약</h1><p class="funding-note">지금은 결제수단을 등록합니다. 프로젝트가 마감되고 목표를 달성하면 등록한 결제수단으로 결제를 시도합니다.</p>
<section class="funding-card"><h2>신청 리워드</h2>
<% for(FundingDraft.Item item:draft.items){ProductDTO p=products.get(item.productId); %>
<div class="funding-line"><strong><%= FundingWeb.html(p.getTitle()) %></strong><br>
<%= FundingWeb.html(item.rewardName) %> · <%= item.quantity %>개 · <%= nf.format(item.amount) %>원<br>
</div>
<% } %><h3>결제 예정 총액 <%= nf.format(draft.total()) %>원</h3>
<p class="funding-note">장바구니에 여러 프로젝트가 있으면 각 프로젝트의 마감일과 성공 여부에 따라 따로 결제됩니다.</p></section>
<input type="hidden" id="customerEmail" value="<%= FundingWeb.html(user.get("email")) %>"><form id="orderForm" action="OrderProcess.wa" method="post">
<input type="hidden" name="reservation_id" value="<%= draft.id %>">
<input type="hidden" name="csrf" value="<%= FundingWeb.csrf(session) %>">
<input type="hidden" name="address" id="finalAddress">
<section class="funding-card"><h2>배송지</h2>
<label for="receiver_name">수령인</label><input id="receiver_name" name="receiver_name" maxlength="50" required value="<%= FundingWeb.html(user.get("name")) %>">
<label for="receiver_phone">연락처</label><input id="receiver_phone" name="receiver_phone" maxlength="30" required value="<%= FundingWeb.html(user.get("phone")) %>">
<label for="baseAddress">주소</label><input id="baseAddress" required maxlength="180" value="<%= FundingWeb.html(user.get("address")) %>">
<button type="button" onclick="findOrderAddr()">우편번호 검색</button>
<input id="detailAddress" maxlength="60" placeholder="상세 주소">
</section>
<section class="funding-card"><h2>결제수단 등록</h2><label for="method">결제사</label>
<select id="method" name="method">
<% for(String method: Arrays.asList("KAKAOPAY","TOSSPAYMENTS","NHN_KCP")) { %>
<option value="<%=method%>" data-channel="<%=FundingWeb.html(api.value(method))%>"><%=method.equals("KAKAOPAY")?"카카오페이":method.equals("NHN_KCP")?"NHN KCP":"토스페이먼츠"%></option>
<% } %></select>
<input type="hidden" name="billingKey">
<label><input id="agree" type="checkbox" required> 프로젝트 마감 후 펀딩 성공 시 결제되는 것에 동의합니다.</label>
<p class="funding-note">카드번호는 포트원/결제대행사 창에서 입력합니다. 우리 서버에는 카드번호를 저장하지 않습니다.</p>
<button id="reserveButton" class="funding-primary" type="submit">카드 등록하고 펀딩 신청하기</button>
<p id="message" role="status"></p></section></form></main>
<script>
const storeId='<%= api.value("storeId").replaceAll("[^a-zA-Z0-9_-]","") %>';
const issueId='<%= draft.billingRequestUid %>';
const customerId='<%= draft.id %>';
let registering=false;
function findOrderAddr(){new daum.Postcode({oncomplete:function(data){document.getElementById('baseAddress').value='('+data.zonecode+') '+(data.roadAddress||data.jibunAddress);document.getElementById('detailAddress').focus();}}).open();}
document.getElementById('orderForm').addEventListener('submit',async function(event){
    event.preventDefault();
    if(registering||!this.reportValidity())return;
    const address=(document.getElementById('baseAddress').value+' '+document.getElementById('detailAddress').value).trim();
    if(address.length>255){alert('주소는 255자 이내로 입력하세요.');return;}
    document.getElementById('finalAddress').value=address;
    registering=true;document.getElementById('reserveButton').disabled=true;
    const form=this;
    try {
        const method=form.elements.method;
        const redirect=new URL('wadiz_billing_return.jsp',location.href);
        redirect.searchParams.set('draft',customerId);
        sessionStorage.setItem('funding:'+customerId,JSON.stringify(Object.fromEntries(new FormData(form))));
        const result=await PortOne.requestIssueBillingKey({
            storeId,channelKey:method.selectedOptions[0].dataset.channel,
            billingKeyMethod:method.value==='KAKAOPAY'?'EASY_PAY':'CARD',
            issueId,issueName:'펀딩 결제수단 등록',displayAmount:<%=draft.total()%>,currency:'CURRENCY_KRW',
            customer:{customerId,fullName:form.receiver_name.value,phoneNumber:form.receiver_phone.value,
                email:document.getElementById('customerEmail').value},redirectUrl:redirect.href
        });
        if (!result || result.code || !result.billingKey) throw Error(result && result.message || '결제수단 등록을 완료하지 못했습니다.');
        form.elements.billingKey.value=result.billingKey;
        sessionStorage.removeItem('funding:'+customerId);
        form.submit();
    } catch(error) {
        form.querySelector('#message').textContent=error.message;
        registering=false;document.getElementById('reserveButton').disabled=false;
    }
});
</script></body></html>
