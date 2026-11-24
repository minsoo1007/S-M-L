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
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/wadiz_style.css?v=19">
    <script src="//t1.daumcdn.net/mapjsapi/bundle/postcode/prod/postcode.v2.js"></script>
<script src="https://cdn.portone.io/v2/browser-sdk.js"></script>
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/order_pages.css?v=1">
    <script src="<%= request.getContextPath() %>/js/wadiz_order_images.js?v=1"></script>
</head>
<body class="wadiz-order-page">

<!-- 상단 헤더 + 진행 단계 표시 바 (Step Indicator) -->
<header>
    <div class="inner order-header-width">
        <div class="order-header-nav">
            <a href="Main.wa" class="logo">S-M-L 안전결제</a>
            <div class="order-step-header">
                <span>01 리워드 선택</span>
                <i class="fa-solid fa-chevron-right order-step-chevron"></i>
                <span class="step-active">02 주문/결제 작성</span>
                <i class="fa-solid fa-chevron-right order-step-chevron"></i>
                <span>03 펀딩 신청 완료</span>
            </div>
        </div>
        <a href="<%= draft.items.size()==1 ? "Detail.wa?id="+draft.items.get(0).productId : "Cart.wa" %>" class="order-back-link">← <%= draft.items.size()==1 ? "상품 상세로 돌아가기" : "장바구니로 돌아가기" %></a>
    </div>
</header>

<div class="container order-content-width">
    <!-- ★ WadizFrontController 15번 매핑인 OrderProcess.wa로 정확히 연결 ★ -->
    <form id="orderForm" action="OrderProcess.wa" method="post" data-store-id="<%= FundingWeb.html(api.value("storeId").replaceAll("[^a-zA-Z0-9_-]", "")) %>" data-issue-id="<%= FundingWeb.html(draft.billingRequestUid) %>" data-customer-id="<%= FundingWeb.html(draft.id) %>" data-display-amount="<%= draft.total() %>">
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
                    <div class="order-product-row">
                        <img src="<%= FundingWeb.html(p.getThumbnailUrl()) %>" class="order-product-thumbnail" data-fallback-src="https://placehold.co/160x120/f1f3f5/adb5bd?text=S-M-L">
                        <div class="order-product-info">
                            <div class="order-product-maker"><%= FundingWeb.html(p.getCategory()) %> · <%= FundingWeb.html(p.getMaker()) %></div>
                            <div class="order-product-title"><%= FundingWeb.html(p.getTitle()) %></div>
                            <div class="order-product-option">
                                선택 옵션: <strong><%= FundingWeb.html(item.rewardName) %></strong> (수량 <%= item.quantity %>개)
                            </div>
                        </div>
                        <div class="order-product-price">
                            <div class="order-product-price-label">리워드 합계</div>
                            <div class="order-product-amount"><%= nf.format(item.amount) %>원</div>
                        </div>
                    </div>
<% } %>
                </div>

                <!-- 2. 리워드 배송지 정보 + 배송 요청사항 -->
                <div class="panel">
                    <div class="order-shipping-heading">
                        <h3 class="order-shipping-title">🚚 2. 리워드 배송지 및 요청사항</h3>
                        <div class="order-shipping-actions">
                            <label class="order-same-user-label">
                                <input type="checkbox" id="sameAsUserChk" checked class="order-same-user-check">
                                내 회원정보(기본 배송지)와 동일
                            </label>
                            <a href="MyPage.wa?tab=shipping#defaultAddressSection" class="order-address-link">
                                ⚙️ 기본배송지 설정
                            </a>
                        </div>
                    </div>

                    <div class="order-shipping-grid">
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
                    <div class="addr-row order-address-row">
                        <input type="text" id="base_address" value="<%= FundingWeb.html(defaultAddr1) %>" placeholder="우편번호 검색을 클릭하세요" required data-order-action="address" class="order-address-input">
                        <button type="button" class="btn-addr" data-order-action="address">우편번호 검색</button>
                    </div>
                    <input type="text" id="detail_address" value="<%= FundingWeb.html(defaultAddr2) %>" placeholder="상세 주소 입력 (예: 101동 1202호, 없을 경우 비워두셔도 됩니다)">

                    <label class="order-memo-label">📦 배송 시 요청사항</label>
                    <select data-default="<%= FundingWeb.html(defaultReq) %>" id="delivery_memo_select">
                        <option value="문 앞에 놓아주세요">문 앞에 놓아주세요</option>
                        <option value="경비실에 맡겨주세요">경비실에 맡겨주세요</option>
                        <option value="배송 전 미리 연락 바랍니다">배송 전 미리 연락 바랍니다</option>
                        <option value="택배함에 넣어주세요">택배함에 넣어주세요</option>
                        <option value="DIRECT">직접 입력하기</option>
                    </select>
                    <input type="text" id="custom_memo_input" placeholder="택배 기사님께 전달할 메시지를 직접 입력해 주세요" class="order-custom-memo">
                </div>

                <!-- 3. 서포터 공개 여부 설정 (크라우드펀딩 전용 옵션) -->
                <div class="panel">
                    <h3>🔓 3. 서포터 참여 내역 공개 설정</h3>
                    <p class="order-privacy-note">
                        프로젝트 상세 페이지의 참여 서포터 목록에 내 이름과 펀딩 금액을 공개할지 선택할 수 있습니다.
                    </p>
                    <div class="privacy-option-grid">
                        <label class="privacy-radio-card">
                            <input type="radio" name="privacy_opt" value="public" checked class="order-privacy-check">
                            <div>
                                <div class="order-privacy-title">🙋‍♂️ 이름 · 펀딩 금액 공개</div>
                                <div class="order-privacy-description">응원 피드에 내 닉네임으로 표시</div>
                            </div>
                        </label>
                        <label class="privacy-radio-card">
                            <input type="radio" name="privacy_opt" value="anon" class="order-privacy-check">
                            <div>
                                <div class="order-privacy-title">🕶️ 익명 서포터로 참여</div>
                                <div class="order-privacy-description">'익명서포터'로 안전하게 가림 처리</div>
                            </div>
                        </label>
                    </div>
                </div>

                <!-- 4. 결제 수단 선택 -->
                <div class="panel order-payment-panel">
                    <h3>💳 4. 결제 수단 선택</h3>
                    <label class="order-payment-label">원하시는 간편결제 수단을 선택해 주세요 (선택지에 따라 전용 결제창이 실행됩니다)</label>

                    <div class="pay-method-grid">
<% for(String provider:Arrays.asList("TOSSPAYMENTS","KAKAOPAY","NHN_KCP")){ %>
<button class="pay-method-item" type="button" data-provider="<%=provider%>"><i class="fa-solid <%=provider.equals("KAKAOPAY")?"fa-comment":"fa-credit-card"%>"></i><span><%=provider.equals("KAKAOPAY")?"카카오페이 (KAKAOPAY)":provider.equals("NHN_KCP")?"NHN KCP":"신용/체크카드 (토스페이먼츠)"%></span></button>
<% } %>
                    </div>

                    <div id="payMethodGuideBox" class="pay-method-guide order-payment-panel">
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
                        <span class="order-safe-badge">안심보증 적용</span>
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
                        <strong class="order-free-shipping">무료배송 (0원)</strong>
                    </div>
                    <div class="receipt-row">
                        <span>예상 발송 시작일</span>
                        <strong>펀딩 종료 후 7일 이내</strong>
                    </div>

                    <div class="receipt-total-row">
                        <span class="order-total-label">결제 예정 총액</span>
                        <span class="receipt-total-price"><%= nf.format(amount) %>원</span>
                    </div>

                    <!-- 필수 약관 전체 동의 체크박스 -->
                    <div class="terms-agree-box">
                        <label class="terms-all-label">
                            <input type="checkbox" id="agreeAllChk" class="order-privacy-check">
                            <span>주문 내용 확인 및 전체 약관 동의</span>
                        </label>
                        <label class="terms-item-label">
                            <span><input type="checkbox" class="term-chk order-term-check" required> [필수] 프로젝트 마감 후 펀딩 성공 시 결제 동의</span>
                            <a href="#" data-order-term="billing" class="order-term-link">보기</a>
                        </label>
                        <label class="terms-item-label">
                            <span><input type="checkbox" class="term-chk order-term-check" required> [필수] 메이커에 대한 개인정보 제3자 제공 동의</span>
                            <a href="#" data-order-term="sharing" class="order-term-link">보기</a>
                        </label>
                        <label class="terms-item-label">
                            <span><input type="checkbox" class="term-chk order-term-check" required> [필수] S-M-L 펀딩금 반환 정책 안내 확인</span>
                            <a href="#" data-order-term="refund" class="order-term-link">보기</a>
                        </label>
                    </div>

                    <!-- 메인 결제 실행 버튼 -->
                    <button type="submit" id="reserveButton" class="btn-pay order-reserve-button" >
💳 <%=nf.format(amount)%>원 펀딩 예약하기
                    </button>
                    <div id="message" class="reservation-error" role="alert" hidden></div>
                </div>

                <!-- 우측 하단 안심 펀딩 안내 배지 -->
                <div class="order-secure-note">
                    🛡️ <strong class="order-secure-title">S-M-L 안심 결제 시스템</strong><br>
                    프로젝트 마감 후 펀딩 성공 시 등록한 결제수단으로 결제됩니다.
                </div>
            </div>

        </div>
    </form>
</div>
<jsp:include page="wadiz_footer.jsp"/>
<script src="<%= request.getContextPath() %>/js/wadiz_order.js?v=1"></script></body></html>
