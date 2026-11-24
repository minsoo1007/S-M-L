const serverDefName = document.getElementById('receiver_name').value;
const serverDefPhone = document.getElementById('receiver_phone').value;
const serverDefAddr1 = document.getElementById('base_address').value;
const serverDefAddr2 = document.getElementById('detail_address').value;
const serverDefReq = document.getElementById('delivery_memo_select').dataset.default;
// 페이지 로드 시 마이페이지(localStorage 또는 session)에 저장된 기본 배송지 자동 적용!
window.addEventListener('DOMContentLoaded', () => {
    const chk = document.getElementById('sameAsUserChk');
    if (chk && chk.checked) {
        toggleDefaultUserInfo(chk, true);
    }
});

// 마이페이지(localStorage 우선 -> 서버 세션/DB 폴백)에서 최신 기본 배송지 가져오기
function getMyDefaultShippingInfo() {
    let localSaved = null;
    try {
        localSaved = JSON.parse(localStorage.getItem('sml_default_shipping_addr') || 'null');
    } catch (e) {}

    const finalName = (localSaved && localSaved.name) ? localSaved.name : serverDefName;
    const finalPhone = (localSaved && localSaved.phone) ? localSaved.phone : serverDefPhone;
    const finalAddr1 = (localSaved && localSaved.addr1) ? localSaved.addr1 : serverDefAddr1;
    const finalAddr2 = (localSaved && localSaved.addr2 !== undefined) ? localSaved.addr2 : serverDefAddr2;
    const finalReq = (localSaved && localSaved.req) ? localSaved.req : serverDefReq;

    return {
        name: finalName,
        phone: finalPhone,
        addr1: finalAddr1,
        addr2: finalAddr2,
        req: finalReq,
        hasSavedAddr: !!(finalAddr1 && finalAddr1.trim().length > 0)
    };
}

// ★ [내 회원정보(기본 배송지)와 동일] 체크박스 완벽 구동 함수 ★
function toggleDefaultUserInfo(chk, isInitialLoad) {
    const info = getMyDefaultShippingInfo();

    if (chk.checked) {
        // 만약 마이페이지에 아직 기본 배송지가 등록되어 있지 않고, 사용자가 직접 체크박스를 클릭했을 때 안내
        if (!info.hasSavedAddr && !isInitialLoad) {
            if (confirm('📍 아직 마이페이지에 등록된 기본 배송지가 없습니다.\n\n[확인]을 누르시면 마이페이지 기본 배송지 설정 화면으로 이동합니다.')) {
                location.href = 'MyPage.wa?tab=shipping#defaultAddressSection';
                return;
            }
        }

        document.getElementById('receiver_name').value = info.name || '';
        document.getElementById('receiver_phone').value = info.phone || '';
        document.getElementById('base_address').value = info.addr1 || '';
        document.getElementById('detail_address').value = info.addr2 || '';

        if (info.req) {
            const memoSel = document.getElementById('delivery_memo_select');
            for (let i = 0; i < memoSel.options.length; i++) {
                if (memoSel.options[i].value === info.req || memoSel.options[i].text.includes(info.req)) {
                    memoSel.selectedIndex = i;
                    toggleCustomMemo(memoSel);
                    break;
                }
            }
        }
    } else {
        // 체크 해제 시 새 배송지를 입력할 수 있도록 전체 비우기
        document.getElementById('receiver_name').value = '';
        document.getElementById('receiver_phone').value = '';
        document.getElementById('base_address').value = '';
        document.getElementById('detail_address').value = '';
        document.getElementById('receiver_name').focus();
    }
}

function toggleCustomMemo(sel) {
    const customInput = document.getElementById('custom_memo_input');
    if (sel.value === 'DIRECT') {
        customInput.style.display = 'block';
        customInput.focus();
    } else {
        customInput.style.display = 'none';
    }
}

function toggleAllTerms(allChk) {
    document.querySelectorAll('.term-chk').forEach(cb => {
        cb.checked = allChk.checked;
    });
}

function syncAllChk() {
    const allTerms = document.querySelectorAll('.term-chk');
    const checkedTerms = document.querySelectorAll('.term-chk:checked');
    document.getElementById('agreeAllChk').checked = (allTerms.length === checkedTerms.length);
}

function findOrderAddr() {
    new daum.Postcode({
        oncomplete: function(data) {
            const road = data.roadAddress || data.jibunAddress;
            document.getElementById('base_address').value = "(" + data.zonecode + ") " + road;
            document.getElementById('detail_address').focus();
        }
    }).open();
}

function selectProvider(button){
 const method=document.getElementById('method');
 method.value=button.dataset.provider;
 document.querySelectorAll('[data-provider]').forEach(el=>{
 el.classList.toggle('active-card',el===button);
 el.setAttribute('aria-pressed',String(el===button));
 });
 document.getElementById('payMethodGuideBox').textContent=button.textContent.trim()+' 결제창에서 결제수단을 등록합니다.';
}
selectProvider(document.querySelector('[data-provider="'+document.getElementById('method').value+'"]'));

const orderConfig = document.getElementById('orderForm').dataset;
const storeId = orderConfig.storeId;
const issueId = orderConfig.issueId;
const customerId = orderConfig.customerId;
let registering=false;

document.getElementById('orderForm').addEventListener('submit',async function(event){
    event.preventDefault();
    if(registering||!this.reportValidity())return;
    const memo = document.getElementById('delivery_memo_select').value;
    const note = memo === 'DIRECT' ? document.getElementById('custom_memo_input').value.trim() : memo;
    const address = [document.getElementById('base_address').value, document.getElementById('detail_address').value, note ? '[배송메모: '+note+']' : ''].filter(Boolean).join(' ').trim();
    if(address.length>255){alert('주소는 255자 이내로 입력하세요.');return;}
    document.getElementById('finalAddress').value=address;
    registering=true;document.getElementById('reserveButton').disabled=true;
    const form=this;
    const errorBox = form.querySelector('#message');
    errorBox.hidden = true;
    errorBox.textContent = '';
    try {
        const method=form.elements.method;
        const redirect=new URL('wadiz_billing_return.jsp',location.href);
        redirect.searchParams.set('draft',customerId);
        sessionStorage.setItem('funding:'+customerId,JSON.stringify(Object.fromEntries(new FormData(form))));
        const result=await PortOne.requestIssueBillingKey({
            storeId,channelKey:method.selectedOptions[0].dataset.channel,
            billingKeyMethod:method.value==='KAKAOPAY'?'EASY_PAY':'CARD',
            issueId,issueName:'펀딩 결제수단 등록',displayAmount:Number(orderConfig.displayAmount),currency:'CURRENCY_KRW',
            customer:{customerId,fullName:form.receiver_name.value,phoneNumber:form.receiver_phone.value,
                email:document.getElementById('customerEmail').value},redirectUrl:redirect.href
        });
        if (!result || result.code || !result.billingKey) {
            const error = new Error(result?.message || '결제수단 등록에 실패했습니다.');
            error.code = result?.code;
            throw error;
        }
        form.elements.billingKey.value=result.billingKey;
        sessionStorage.removeItem('funding:'+customerId);
        form.submit();
    } catch (error) {
        const invalidCardNumber =
            error?.code === 'INVALID_CARD_NUMBER' ||
            /\bINVALID_CARD_NUMBER\b/i.test(error?.message || '');

        errorBox.textContent = invalidCardNumber
            ? '카드번호를 다시 확인해 주세요.'
            : '결제수단을 등록하지 못했습니다. 잠시 후 다시 시도해 주세요.';
        errorBox.hidden = false;

        registering = false;
        document.getElementById('reserveButton').disabled = false;
    }
});

// Page controls formerly wired with inline event attributes.
document.getElementById('sameAsUserChk').addEventListener('change', event => toggleDefaultUserInfo(event.currentTarget, false));
document.querySelectorAll('[data-order-action="address"]').forEach(el => el.addEventListener('click', findOrderAddr));
document.getElementById('delivery_memo_select').addEventListener('change', event => toggleCustomMemo(event.currentTarget));
document.querySelectorAll('[data-provider]').forEach(el => el.addEventListener('click', event => selectProvider(event.currentTarget)));
document.getElementById('agreeAllChk').addEventListener('change', event => toggleAllTerms(event.currentTarget));
document.querySelectorAll('.term-chk').forEach(el => el.addEventListener('change', syncAllChk));

const orderTermMessages = {
    billing: '리워드 제작 및 결제 진행에 관한 약관입니다.',
    sharing: '리워드 배송을 위해 메이커에게 배송지 정보가 제공됩니다.',
    refund: '하자가 있거나 미발송 시 100% 환불을 보장합니다.'
};
document.querySelectorAll('[data-order-term]').forEach(el => {
    el.addEventListener('click', event => {
        event.preventDefault();
        alert(orderTermMessages[event.currentTarget.dataset.orderTerm]);
    });
});
