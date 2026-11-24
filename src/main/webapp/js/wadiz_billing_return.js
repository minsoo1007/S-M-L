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
