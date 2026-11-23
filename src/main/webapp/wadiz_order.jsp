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

long amount=draft.total();
long quantity=0;
for(FundingDraft.Item row:draft.items) quantity+=row.quantity;
Map<String,String> userDetail=user;
String sessionUname=(String)session.getAttribute("user_name");
    // ★ 마이페이지에서 저장한 기본 배송지(session) -> DB 회원정보(userDetail) 순서로 가져오기 ★
    String defaultName = (String) session.getAttribute("sml_def_name");
    if (defaultName == null || defaultName.isEmpty()) {
        defaultName = (userDetail != null && userDetail.get("name") != null) ? userDetail.get("name") : (sessionUname != null ? sessionUname : "");
    }

    String defaultPhone = (String) session.getAttribute("sml_def_phone");
    if (defaultPhone == null || defaultPhone.isEmpty()) {
        defaultPhone = (userDetail != null && userDetail.get("phone") != null) ? userDetail.get("phone") : "";
    }

    String defaultAddr1 = (String) session.getAttribute("sml_def_addr1");
    if (defaultAddr1 == null || defaultAddr1.isEmpty()) {
        defaultAddr1 = (userDetail != null && userDetail.get("address") != null) ? userDetail.get("address") : "";
    }

    String defaultAddr2 = (String) session.getAttribute("sml_def_addr2");
    if (defaultAddr2 == null) defaultAddr2 = "";

    String defaultReq = (String) session.getAttribute("sml_def_req");
    if (defaultReq == null || defaultReq.isEmpty()) defaultReq = "문 앞에 놓아주세요";

%>
<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>리워드 펀딩 결제 - S-M-L</title>
    <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css" />
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <link rel="stylesheet" href="wadiz_style.css?v=19">
    <script src="//t1.daumcdn.net/mapjsapi/bundle/postcode/prod/postcode.v2.js"></script>
<script src="https://cdn.portone.io/v2/browser-sdk.js"></script>
</head>
<style>
    .reservation-error {
        margin-top: 12px;
        padding: 12px 14px;
        border: 1px solid #ffc9c9;
        border-radius: 8px;
        background: #fff5f5;
        color: #c92a2a;
        font-size: 14px;
        line-height: 1.5;
    }
</style>
<body>

<!-- 상단 헤더 + 진행 단계 표시 바 (Step Indicator) -->
<header>
    <div class="inner" style="max-width:1120px;">
        <div style="display:flex; align-items:center; gap:24px;">
            <a href="Main.wa" class="logo">S-M-L 안전결제</a>
            <div class="order-step-header">
                <span>01 리워드 선택</span>
                <i class="fa-solid fa-chevron-right" style="font-size:10px;"></i>
                <span class="step-active">02 주문/결제 작성</span>
                <i class="fa-solid fa-chevron-right" style="font-size:10px;"></i>
                <span>03 펀딩 신청 완료</span>
            </div>
        </div>
        <a href="<%= draft.items.size()==1 ? "Detail.wa?id="+draft.items.get(0).productId : "Cart.wa" %>" style="text-decoration:none; font-weight:700; color:#495057; font-size:14px;">← <%= draft.items.size()==1 ? "상품 상세로 돌아가기" : "장바구니로 돌아가기" %></a>
    </div>
</header>

<div class="container" style="max-width:1120px; margin-top:26px;">
    <!-- ★ WadizFrontController 15번 매핑인 OrderProcess.wa로 정확히 연결 ★ -->
    <form id="orderForm" action="OrderProcess.wa" method="post">
<input type="hidden" id="customerEmail" value="<%= FundingWeb.html(user.get("email")) %>">
<input type="hidden" name="reservation_id" value="<%= draft.id %>">
<input type="hidden" name="csrf" value="<%= FundingWeb.csrf(session) %>">
<input type="hidden" name="address" id="finalAddress">

<select hidden id="method" name="method">
<% for(String method: Arrays.asList("KAKAOPAY","TOSSPAYMENTS","NHN_KCP")) { %>
<option value="<%=method%>" data-channel="<%=FundingWeb.html(api.value(method))%>"><%=method.equals("KAKAOPAY")?"카카오페이":method.equals("NHN_KCP")?"NHN KCP":"토스페이먼츠"%></option>
<% } %></select>
<input type="hidden" name="billingKey">

        <div class="order-two-col">
            
            <!-- ===============================================================
                 왼쪽 컬럼: 1) 리워드 확인 + 2) 배송지 & 배송메모 + 3) 공개설정 + 4) 결제수단
                 =============================================================== -->
            <div>
                <!-- 1. 선택한 리워드 및 수량 확인 -->
                <div class="panel">
                    <h3>🎁 1. 선택한 리워드 및 수량 확인</h3>
<% for(FundingDraft.Item item:draft.items){ProductDTO p=products.get(item.productId); %>
                    <div style="display:flex; gap:16px; align-items:center;">
                        <img src="<%= FundingWeb.html(p.getThumbnailUrl()) %>" style="width:105px; height:78px; object-fit:cover; border-radius:10px; border:1px solid #e9ecef;" onerror="this.src='https://placehold.co/160x120/f1f3f5/adb5bd?text=S-M-L';">
                        <div style="flex:1;">
                            <div style="font-size:12px; color:#00c4c4; font-weight:800;"><%= FundingWeb.html(p.getCategory()) %> · <%= FundingWeb.html(p.getMaker()) %></div>
                            <div style="font-size:16px; font-weight:800; color:#212529; margin:3px 0;"><%= FundingWeb.html(p.getTitle()) %></div>
                            <div style="font-size:13.5px; color:#495057;">
                                선택 옵션: <strong><%= FundingWeb.html(item.rewardName) %></strong> (수량 <%= item.quantity %>개)
                            </div>
                        </div>
                        <div style="text-align:right;">
                            <div style="font-size:12px; color:#868e96;">리워드 합계</div>
                            <div style="font-size:20px; font-weight:900; color:#00c4c4;"><%= nf.format(item.amount) %>원</div>
                        </div>
                    </div>
<% } %>
                </div>

                <!-- 2. 리워드 배송지 정보 + 배송 요청사항 -->
                <div class="panel">
                    <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:14px; padding-bottom:10px; border-bottom:1px solid #f1f3f5; flex-wrap:wrap; gap:8px;">
                        <h3 style="margin:0; padding:0; border:none;">🚚 2. 리워드 배송지 및 요청사항</h3>
                        <div style="display:flex; align-items:center; gap:10px;">
                            <label style="margin:0; font-size:13px; font-weight:800; color:#00c4c4; display:flex; align-items:center; gap:6px; cursor:pointer;">
                                <input type="checkbox" id="sameAsUserChk" checked onchange="toggleDefaultUserInfo(this, false)" style="width:15px; height:15px; accent-color:#00c4c4;">
                                내 회원정보(기본 배송지)와 동일
                            </label>
                            <a href="MyPage.wa?tab=shipping#defaultAddressSection" style="font-size:11.5px; font-weight:800; color:#495057; background:#f1f3f5; padding:4px 9px; border-radius:6px; text-decoration:none; border:1px solid #dee2e6;">
                                ⚙️ 기본배송지 설정
                            </a>
                        </div>
                    </div>

                    <div style="display:grid; grid-template-columns:1fr 1fr; gap:12px;">
                        <div>
                            <label>수령인 이름 *</label>
                            <input type="text" name="receiver_name" id="receiver_name" value="<%= FundingWeb.html(defaultName) %>" placeholder="수령인 성함을 입력하세요" required>
                        </div>
                        <div>
                            <label>수령인 연락처 *</label>
                            <input type="text" name="receiver_phone" id="receiver_phone" value="<%= FundingWeb.html(defaultPhone) %>" placeholder="010-0000-0000" required>
                        </div>
                    </div>

                    <label>배송지 주소 *</label>
                    <div class="addr-row" style="margin-bottom:8px;">
                        <input type="text" id="base_address" value="<%= FundingWeb.html(defaultAddr1) %>" placeholder="우편번호 검색을 클릭하세요" required onclick="findOrderAddr()" style="cursor:pointer;">
                        <button type="button" class="btn-addr" onclick="findOrderAddr()">우편번호 검색</button>
                    </div>
                    <input type="text" id="detail_address" value="<%= FundingWeb.html(defaultAddr2) %>" placeholder="상세 주소 입력 (예: 101동 1202호, 없을 경우 비워두셔도 됩니다)">

                    <label style="margin-top:14px;">📦 배송 시 요청사항</label>
                    <select data-default="<%= FundingWeb.html(defaultReq) %>" id="delivery_memo_select" onchange="toggleCustomMemo(this)">
                        <option value="문 앞에 놓아주세요">문 앞에 놓아주세요</option>
                        <option value="경비실에 맡겨주세요">경비실에 맡겨주세요</option>
                        <option value="배송 전 미리 연락 바랍니다">배송 전 미리 연락 바랍니다</option>
                        <option value="택배함에 넣어주세요">택배함에 넣어주세요</option>
                        <option value="DIRECT">직접 입력하기</option>
                    </select>
                    <input type="text" id="custom_memo_input" placeholder="택배 기사님께 전달할 메시지를 직접 입력해 주세요" style="display:none; margin-top:8px;">
                </div>

                <!-- 3. 서포터 공개 여부 설정 (크라우드펀딩 전용 옵션) -->
                <div class="panel">
                    <h3>🔓 3. 서포터 참여 내역 공개 설정</h3>
                    <p style="font-size:12.5px; color:#868e96; margin-bottom:10px;">
                        프로젝트 상세 페이지의 참여 서포터 목록에 내 이름과 펀딩 금액을 공개할지 선택할 수 있습니다.
                    </p>
                    <div class="privacy-option-grid">
                        <label class="privacy-radio-card">
                            <input type="radio" name="privacy_opt" value="public" checked style="width:16px; height:16px; accent-color:#00c4c4;">
                            <div>
                                <div style="color:#212529;">🙋‍♂️ 이름 · 펀딩 금액 공개</div>
                                <div style="font-size:11.5px; color:#868e96; font-weight:500;">응원 피드에 내 닉네임으로 표시</div>
                            </div>
                        </label>
                        <label class="privacy-radio-card">
                            <input type="radio" name="privacy_opt" value="anon" style="width:16px; height:16px; accent-color:#00c4c4;">
                            <div>
                                <div style="color:#212529;">🕶️ 익명 서포터로 참여</div>
                                <div style="font-size:11.5px; color:#868e96; font-weight:500;">'익명서포터'로 안전하게 가림 처리</div>
                            </div>
                        </label>
                    </div>
                </div>

                <!-- 4. 결제 수단 선택 -->
                <div class="panel" style="margin-bottom:0;">
                    <h3>💳 4. 결제 수단 선택</h3>
                    <label style="margin-bottom:8px;">원하시는 간편결제 수단을 선택해 주세요 (선택지에 따라 전용 결제창이 실행됩니다)</label>

                    <div class="pay-method-grid">
<% for(String provider:Arrays.asList("TOSSPAYMENTS","KAKAOPAY","NHN_KCP")){ %>
<button class="pay-method-item" type="button" data-provider="<%=provider%>" onclick="selectProvider(this)"><i class="fa-solid <%=provider.equals("KAKAOPAY")?"fa-comment":"fa-credit-card"%>"></i><span><%=provider.equals("KAKAOPAY")?"카카오페이 (KAKAOPAY)":provider.equals("NHN_KCP")?"NHN KCP":"신용/체크카드 (토스페이먼츠)"%></span></button>
<% } %>
                    </div>

                    <div id="payMethodGuideBox" class="pay-method-guide" style="margin-bottom:0;">
                        💳 <strong>신용/체크카드 앱카드 간편결제:</strong> 전 카드사 2~6개월 무이자 할부 지원 및 원클릭 PIN 번호 결제가 진행됩니다.
                    </div>
                </div>
            </div>

            <!-- ===============================================================
                 오른쪽 컬럼: Sticky 최종 결제 금액 명세서 (영수증) & 필수 약관 동의
                 =============================================================== -->
            <div class="receipt-sticky-box">
                <div class="receipt-card">
                    <div class="receipt-title">
                        <span>🧾 최종 결제 금액 명세서</span>
                        <span style="font-size:11.5px; background:#e6fcf5; color:#0ca678; padding:3px 8px; border-radius:6px; font-weight:800;">안심보증 적용</span>
                    </div>

                    <div class="receipt-row">
                        <span>선택 리워드 단가</span>
<strong><%= draft.items.size()==1 ? nf.format(amount/Math.max(1L,quantity))+"원" : "리워드별 상이" %></strong>
                    </div>
                    <div class="receipt-row">
                        <span>선택 수량</span>
                        <strong><%= quantity %>개</strong>
                    </div>
                    <div class="receipt-row">
                        <span>리워드 배송비</span>
                        <strong style="color:#00c4c4;">무료배송 (0원)</strong>
                    </div>
                    <div class="receipt-row">
                        <span>예상 발송 시작일</span>
                        <strong>펀딩 종료 후 7일 이내</strong>
                    </div>

                    <div class="receipt-total-row">
                        <span style="font-size:15px; font-weight:900; color:#212529;">결제 예정 총액</span>
                        <span class="receipt-total-price"><%= nf.format(amount) %>원</span>
                    </div>

                    <!-- 필수 약관 전체 동의 체크박스 -->
                    <div class="terms-agree-box">
                        <label class="terms-all-label">
                            <input type="checkbox" id="agreeAllChk" onchange="toggleAllTerms(this)" style="width:16px; height:16px; accent-color:#00c4c4;">
                            <span>주문 내용 확인 및 전체 약관 동의</span>
                        </label>
                        <label class="terms-item-label">
                            <span><input type="checkbox" class="term-chk" required onchange="syncAllChk()" style="accent-color:#00c4c4;"> [필수] 프로젝트 마감 후 펀딩 성공 시 결제 동의</span>
                            <a href="javascript:void(0)" onclick="alert('리워드 제작 및 결제 진행에 관한 약관입니다.')" style="color:#adb5bd; font-size:11.5px;">보기</a>
                        </label>
                        <label class="terms-item-label">
                            <span><input type="checkbox" class="term-chk" required onchange="syncAllChk()" style="accent-color:#00c4c4;"> [필수] 메이커에 대한 개인정보 제3자 제공 동의</span>
                            <a href="javascript:void(0)" onclick="alert('리워드 배송을 위해 메이커에게 배송지 정보가 제공됩니다.')" style="color:#adb5bd; font-size:11.5px;">보기</a>
                        </label>
                        <label class="terms-item-label">
                            <span><input type="checkbox" class="term-chk" required onchange="syncAllChk()" style="accent-color:#00c4c4;"> [필수] S-M-L 펀딩금 반환 정책 안내 확인</span>
                            <a href="javascript:void(0)" onclick="alert('하자가 있거나 미발송 시 100% 환불을 보장합니다.')" style="color:#adb5bd; font-size:11.5px;">보기</a>
                        </label>
                    </div>

                    <!-- 메인 결제 실행 버튼 -->
                    <button type="submit" id="reserveButton" class="btn-pay" style="margin-top:16px;" >
💳 <%=nf.format(amount)%>원 펀딩 예약하기
                    </button>
                    <div id="message" class="reservation-error" role="alert" hidden></div>
                </div>

                <!-- 우측 하단 안심 펀딩 안내 배지 -->
                <div style="background:#fff; border:1px solid #e9ecef; border-radius:12px; padding:14px 16px; font-size:12px; color:#868e96; line-height:1.5;">
                    🛡️ <strong style="color:#212529;">S-M-L 안심 결제 시스템</strong><br>
                    프로젝트 마감 후 펀딩 성공 시 등록한 결제수단으로 결제됩니다.
                </div>
            </div>

        </div>
    </form>
</div>
<jsp:include page="wadiz_footer.jsp"/>
<script>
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
</script>
<script>
const storeId='<%= api.value("storeId").replaceAll("[^a-zA-Z0-9_-]","") %>';
const issueId='<%= draft.billingRequestUid %>';
const customerId='<%= draft.id %>';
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
            issueId,issueName:'펀딩 결제수단 등록',displayAmount:<%=draft.total()%>,currency:'CURRENCY_KRW',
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
</script></body></html>
