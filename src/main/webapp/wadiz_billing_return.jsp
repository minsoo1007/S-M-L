<%@ page contentType="text/html; charset=UTF-8" %>
<!doctype html><html lang="ko"><meta charset="utf-8"><title>펀딩 신청 확인</title>
<p id="status">결제수단 등록을 확인하고 있습니다.</p><a href="MyPage.wa?tab=orders">내 신청 내역</a>
<form method="post" action="OrderProcess.wa"></form>
<script>
const params=new URLSearchParams(location.search);
const storageKey='funding:'+params.get('draft');
try {
    const data=JSON.parse(sessionStorage.getItem(storageKey));
    if(params.has('code') || !params.get('billingKey') || !data) throw Error('신청을 완료하지 못했습니다. 주문서를 다시 열어 주세요.');
    data.billingKey=params.get('billingKey');
    const form=document.forms[0];
    for(const [name,value] of Object.entries(data)){
        const input=document.createElement('input');input.type='hidden';input.name=name;input.value=value;form.append(input);
    }
    history.replaceState(null,'',location.pathname);
    sessionStorage.removeItem(storageKey);
    form.submit();
} catch(error){document.getElementById('status').textContent=error.message;}
</script></html>
