<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.text.NumberFormat, wadiz.product.dto.ProductDTO, wadiz.product.dao.ProductDAO, wadiz.member.dao.MemberDAO" %>
<%
    request.setCharacterEncoding("UTF-8");

    ProductDTO p = (ProductDTO) request.getAttribute("product");
    if (p == null) {
        String pidParam = request.getParameter("id");
        if (pidParam == null || pidParam.isEmpty()) pidParam = request.getParameter("product_id");
        if (pidParam != null && !pidParam.isEmpty()) {
            try {
                ProductDAO fallbackDao = new ProductDAO();
                p = fallbackDao.getProductById(Integer.parseInt(pidParam.trim()));
            } catch (Exception ignored) {}
        }
        if (p == null) {
            response.sendRedirect("Main.wa");
            return;
        }
    }

    Map<String, String> userDetail = (Map<String, String>) request.getAttribute("userDetail");
    if (userDetail == null) {
        userDetail = (Map<String, String>) request.getAttribute("userInfo");
    }

    // 세션에ログイン된 유저 ID로 DB 회원정보 한번 더 조회 (null 방지)
    String sessionUid = (String) session.getAttribute("user_id");
    String sessionUname = (String) session.getAttribute("user_name");
    if (userDetail == null && sessionUid != null && !sessionUid.isEmpty()) {
        try {
            MemberDAO uDao = new MemberDAO();
            userDetail = uDao.getUserDetail(sessionUid);
        } catch (Exception ignored) {}
    }

    String rewardName = (String) request.getAttribute("rewardName");
    if (rewardName == null || rewardName.isEmpty()) rewardName = request.getParameter("reward_name");
    if (rewardName == null || rewardName.isEmpty()) rewardName = "[슈퍼얼리버드] 싱글 리워드 세트";

    int quantity = 1;
    if (request.getAttribute("quantity") != null) {
        quantity = Integer.parseInt(String.valueOf(request.getAttribute("quantity")));
    } else if (request.getParameter("quantity") != null) {
        try { quantity = Math.max(1, Integer.parseInt(request.getParameter("quantity"))); } catch (Exception ignored) {}
    }

    long amount = 39000L;
    if (request.getAttribute("amount") != null) {
        amount = Long.parseLong(String.valueOf(request.getAttribute("amount")));
    } else if (request.getAttribute("totalAmount") != null) {
        amount = Long.parseLong(String.valueOf(request.getAttribute("totalAmount")));
    } else if (request.getParameter("amount") != null) {
        try { amount = Long.parseLong(request.getParameter("amount").replaceAll("[^0-9]", "")); } catch (Exception ignored) {}
    }

    long unitPrice = quantity > 0 ? (amount / quantity) : amount;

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

    String defaultEmail = (userDetail != null && userDetail.get("email") != null && !userDetail.get("email").isEmpty()) 
                        ? userDetail.get("email") : "supporter@sml.kr";

    NumberFormat nf = NumberFormat.getInstance();
    long npayPoint = Math.round(amount * 0.01);
%>
<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <title>리워드 펀딩 결제 - S-M-L</title>
    <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css" />
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <link rel="stylesheet" href="wadiz_style.css?v=19">
    <script src="//t1.daumcdn.net/mapjsapi/bundle/postcode/prod/postcode.v2.js"></script>
    <script src="https://cdn.iamport.kr/v1/iamport.js"></script>
</head>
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
        <a href="Detail.wa?id=<%= p.getId() %>" style="text-decoration:none; font-weight:700; color:#495057; font-size:14px;">← 상품 상세로 돌아가기</a>
    </div>
</header>

<div class="container" style="max-width:1120px; margin-top:26px;">
    <!-- ★ WadizFrontController 15번 매핑인 OrderProcess.wa로 정확히 연결 ★ -->
    <form id="orderForm" action="OrderProcess.wa" method="post">
        <input type="hidden" name="id" value="<%= p.getId() %>">
        <input type="hidden" name="product_id" value="<%= p.getId() %>">
        <input type="hidden" name="productId" value="<%= p.getId() %>">
        <input type="hidden" name="reward_name" value="<%= rewardName %>">
        <input type="hidden" name="rewardName" value="<%= rewardName %>">
        <input type="hidden" name="quantity" value="<%= quantity %>">
        <input type="hidden" name="amount" value="<%= amount %>">
        <input type="hidden" name="totalAmount" value="<%= amount %>">
        <input type="hidden" name="payment_status" id="payment_status" value="SUCCESS">
        <input type="hidden" name="payment_method" id="payment_method_input" value="CARD">
        <!-- 기본 주소 + 상세 주소 + 배송 메모가 합쳐져서 서버로 전송되는 실제 address 필드 -->
        <input type="hidden" name="address" id="final_combined_address" value="<%= defaultAddr1 %>">

        <div class="order-two-col">
            
            <!-- ===============================================================
                 왼쪽 컬럼: 1) 리워드 확인 + 2) 배송지 & 배송메모 + 3) 공개설정 + 4) 결제수단
                 =============================================================== -->
            <div>
                <!-- 1. 선택한 리워드 및 수량 확인 -->
                <div class="panel">
                    <h3>🎁 1. 선택한 리워드 및 수량 확인</h3>
                    <div style="display:flex; gap:16px; align-items:center;">
                        <img src="<%= p.getThumbnailUrl() %>" style="width:105px; height:78px; object-fit:cover; border-radius:10px; border:1px solid #e9ecef;" onerror="this.src='https://placehold.co/160x120/f1f3f5/adb5bd?text=S-M-L';">
                        <div style="flex:1;">
                            <div style="font-size:12px; color:#00c4c4; font-weight:800;"><%= p.getCategory() %> · <%= p.getMaker() %></div>
                            <div style="font-size:16px; font-weight:800; color:#212529; margin:3px 0;"><%= p.getTitle() %></div>
                            <div style="font-size:13.5px; color:#495057;">
                                선택 옵션: <strong><%= rewardName %></strong> (수량 <%= quantity %>개)
                            </div>
                        </div>
                        <div style="text-align:right;">
                            <div style="font-size:12px; color:#868e96;">리워드 합계</div>
                            <div style="font-size:20px; font-weight:900; color:#00c4c4;"><%= nf.format(amount) %>원</div>
                        </div>
                    </div>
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
                            <input type="text" name="receiver_name" id="receiver_name" value="<%= defaultName %>" placeholder="수령인 성함을 입력하세요" required>
                        </div>
                        <div>
                            <label>수령인 연락처 *</label>
                            <input type="text" name="receiver_phone" id="receiver_phone" value="<%= defaultPhone %>" placeholder="010-0000-0000" required>
                        </div>
                    </div>

                    <label>배송지 주소 *</label>
                    <div class="addr-row" style="margin-bottom:8px;">
                        <input type="text" id="base_address" value="<%= defaultAddr1 %>" placeholder="우편번호 검색을 클릭하세요" required onclick="findOrderAddr()" style="cursor:pointer;">
                        <button type="button" class="btn-addr" onclick="findOrderAddr()">우편번호 검색</button>
                    </div>
                    <input type="text" id="detail_address" value="<%= defaultAddr2 %>" placeholder="상세 주소 입력 (예: 101동 1202호, 없을 경우 비워두셔도 됩니다)">

                    <label style="margin-top:14px;">📦 배송 시 요청사항</label>
                    <select id="delivery_memo_select" onchange="toggleCustomMemo(this)">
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
                        <div id="methodCardBtn" class="pay-method-item active-card" onclick="selectPaymentMethod('CARD')">
                            <i class="fa-regular fa-credit-card" style="font-size:20px;"></i>
                            <span>신용/체크카드 간편결제</span>
                        </div>
                        <div id="methodKakaoBtn" class="pay-method-item" onclick="selectPaymentMethod('KAKAOPAY')">
                            <i class="fa-solid fa-comment" style="font-size:20px; color:#3c1e1e;"></i>
                            <span>카카오페이 (KAKAOPAY)</span>
                        </div>
                        <div id="methodNaverBtn" class="pay-method-item" onclick="selectPaymentMethod('NAVERPAY')">
                            <strong style="font-size:18px; font-family:Arial; line-height:1.1;">N Pay</strong>
                            <span>네이버페이 (NAVERPAY)</span>
                        </div>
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
                        <strong><%= nf.format(unitPrice) %>원</strong>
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
                        <span style="font-size:15px; font-weight:900; color:#212529;">총 결제 금액</span>
                        <span class="receipt-total-price"><%= nf.format(amount) %>원</span>
                    </div>

                    <!-- 필수 약관 전체 동의 체크박스 -->
                    <div class="terms-agree-box">
                        <label class="terms-all-label">
                            <input type="checkbox" id="agreeAllChk" checked onchange="toggleAllTerms(this)" style="width:16px; height:16px; accent-color:#00c4c4;">
                            <span>주문 내용 확인 및 전체 약관 동의</span>
                        </label>
                        <label class="terms-item-label">
                            <span><input type="checkbox" class="term-chk" checked onchange="syncAllChk()" style="accent-color:#00c4c4;"> [필수] 리워드 구매조건 및 결제 진행 동의</span>
                            <a href="javascript:void(0)" onclick="alert('리워드 제작 및 결제 진행에 관한 약관입니다.')" style="color:#adb5bd; font-size:11.5px;">보기</a>
                        </label>
                        <label class="terms-item-label">
                            <span><input type="checkbox" class="term-chk" checked onchange="syncAllChk()" style="accent-color:#00c4c4;"> [필수] 메이커에 대한 개인정보 제3자 제공 동의</span>
                            <a href="javascript:void(0)" onclick="alert('리워드 배송을 위해 메이커에게 배송지 정보가 제공됩니다.')" style="color:#adb5bd; font-size:11.5px;">보기</a>
                        </label>
                        <label class="terms-item-label">
                            <span><input type="checkbox" class="term-chk" checked onchange="syncAllChk()" style="accent-color:#00c4c4;"> [필수] S-M-L 펀딩금 반환 정책 안내 확인</span>
                            <a href="javascript:void(0)" onclick="alert('하자가 있거나 미발송 시 100% 환불을 보장합니다.')" style="color:#adb5bd; font-size:11.5px;">보기</a>
                        </label>
                    </div>

                    <!-- 메인 결제 실행 버튼 -->
                    <button type="button" id="mainPaySubmitBtn" class="btn-pay" style="margin-top:16px;" onclick="startPaymentByMethod()">
                        💳 <%= nf.format(amount) %>원 신용/체크카드 결제하기
                    </button>
                </div>

                <!-- 우측 하단 안심 펀딩 안내 배지 -->
                <div style="background:#fff; border:1px solid #e9ecef; border-radius:12px; padding:14px 16px; font-size:12px; color:#868e96; line-height:1.5;">
                    🛡️ <strong style="color:#212529;">S-M-L 안심 결제 시스템</strong><br>
                    결제 완료 후에도 프로젝트 종료 전이라면 언제든 <strong>마이페이지 &gt; 주문내역</strong>에서 즉시 전액 취소(환불)하실 수 있습니다.
                </div>
            </div>

        </div>
    </form>
</div>

<!-- =========================================================================
     [전용 UI 1] 신용/체크카드 ISP · 앱카드 간편결제 모달
     ========================================================================= -->
<div id="cardPgModal" class="modal-overlay">
    <div class="modal-box" style="max-width:440px;">
        <button type="button" class="modal-close" onclick="closePgModals()">&times;</button>

        <div class="pg-modal-header pg-card-theme">
            <div>
                <div style="font-size:11.5px; color:#00c4c4; font-weight:800;">S-M-L SAFE CARD PAY</div>
                <div style="font-size:17px; font-weight:900; margin-top:2px;">💳 신용/체크카드 안전결제</div>
            </div>
            <div style="text-align:right;">
                <div style="font-size:11px; color:#adb5bd;">결제 금액</div>
                <div style="font-size:18px; font-weight:900; color:#00c4c4;"><%= nf.format(amount) %>원</div>
            </div>
        </div>

        <div class="input-group" style="display:grid; grid-template-columns:1.2fr 1fr; gap:10px;">
            <div>
                <label class="input-label">카드사 선택</label>
                <select id="card_company" class="input-field" style="padding:10px 12px;">
                    <option value="삼성카드">삼성카드</option>
                    <option value="현대카드">현대카드</option>
                    <option value="신한카드">신한카드</option>
                    <option value="KB국민카드">KB국민카드</option>
                    <option value="롯데카드">롯데카드</option>
                    <option value="우리/하나카드">우리/하나카드</option>
                </select>
            </div>
            <div>
                <label class="input-label">할부 선택</label>
                <select id="card_installment" class="input-field" style="padding:10px 12px;">
                    <option value="일시불">일시불</option>
                    <option value="2개월 (무이자)">2개월 (무이자)</option>
                    <option value="3개월 (무이자)">3개월 (무이자)</option>
                    <option value="6개월 (무이자)">6개월 (무이자)</option>
                </select>
            </div>
        </div>

        <div class="input-group">
            <label class="input-label">카드 번호 입력</label>
            <div class="card-num-grid">
                <input type="text" class="input-field" maxlength="4" value="4579">
                <input type="text" class="input-field" maxlength="4" value="8201">
                <input type="password" class="input-field" maxlength="4" value="1234">
                <input type="text" class="input-field" maxlength="4" value="9088">
            </div>
        </div>

        <div class="input-group" style="display:grid; grid-template-columns:1fr 1fr; gap:10px;">
            <div>
                <label class="input-label">유효기간 (MM/YY)</label>
                <input type="text" class="input-field" value="09/29" maxlength="5" style="text-align:center;">
            </div>
            <div>
                <label class="input-label">간편결제 비밀번호 (6자리)</label>
                <input type="password" id="card_pin_pw" class="input-field" value="123456" maxlength="6" placeholder="••••••" style="text-align:center; letter-spacing:4px;">
            </div>
        </div>

        <div style="font-size:12px; color:#868e96; background:#f8f9fa; padding:10px 12px; border-radius:8px; margin-bottom:14px;">
            🔒 KISA 표준 256-bit SSL 암호화 보안이 적용된 카드 결제창입니다.
        </div>

        <button type="button" class="btn-login" style="background:#1c1d1e; margin-top:0;" onclick="confirmCardPayment()">
            ✔ <%= nf.format(amount) %>원 카드 승인 및 결제 완료
        </button>
    </div>
</div>

<!-- =========================================================================
     [전용 UI 2] 네이버페이 (N Pay) 간편결제 모달
     ========================================================================= -->
<div id="naverPgModal" class="modal-overlay">
    <div class="modal-box" style="max-width:440px;">
        <button type="button" class="modal-close" onclick="closePgModals()">&times;</button>

        <div class="pg-modal-header pg-npay-theme">
            <div style="display:flex; align-items:center; gap:10px;">
                <span style="background:#fff; color:#03C75A; font-weight:900; padding:4px 8px; border-radius:6px; font-family:Arial;">N Pay</span>
                <span style="font-size:17px; font-weight:900;">네이버페이 간편결제</span>
            </div>
            <div style="text-align:right;">
                <div style="font-size:11px; opacity:0.9;">결제 금액</div>
                <div style="font-size:18px; font-weight:900;"><%= nf.format(amount) %>원</div>
            </div>
        </div>

        <div style="background:#ebfbee; border:1px solid #b2f2bb; border-radius:10px; padding:14px; margin-bottom:14px;">
            <div style="display:flex; justify-content:space-between; font-size:13px; margin-bottom:6px;">
                <span style="color:#2b8a3e; font-weight:700;">보유 N Pay 머니 · 포인트</span>
                <strong style="color:#212529;">150,000원 (즉시 결제 가능)</strong>
            </div>
            <div style="display:flex; justify-content:space-between; font-size:12.5px; padding-top:6px; border-top:1px dashed #8ce99a;">
                <span style="color:#495057;">결제 시 네이버페이 포인트 적립 (1%)</span>
                <strong style="color:#03C75A;">+<%= nf.format(npayPoint) %>원 적립 예정</strong>
            </div>
        </div>

        <div class="input-group">
            <label class="input-label">네이버페이 결제 수단</label>
            <select id="npay_sub_method" class="input-field" style="padding:11px 14px;">
                <option value="NPay머니">N Pay 머니 충전결제 (최대 1.5% 적립)</option>
                <option value="NPay신한카드">네이버페이 등록 카드 (신한 4812-*)</option>
                <option value="NPay계좌">네이버페이 연결 계좌 (카카오뱅크)</option>
            </select>
        </div>

        <div class="input-group">
            <label class="input-label">네이버페이 결제 비밀번호 (6자리)</label>
            <input type="password" id="npay_pin_pw" class="input-field" value="123456" maxlength="6" placeholder="••••••" style="text-align:center; letter-spacing:4px;">
        </div>

        <button type="button" class="btn-login" style="background:#03C75A; color:#fff; margin-top:6px;" onclick="confirmNaverPayment()">
            N Pay <%= nf.format(amount) %>원 결제하기
        </button>
    </div>
</div>

<%@ include file="wadiz_footer.jsp" %>

<script>
const PORTONE_IMP_CODE = "imp54530713";
const totalPayAmount = <%= amount %>;
const formattedAmount = "<%= nf.format(amount) %>";

// 서버 세션 및 DB에서 넘어온 기본 배송지 초기값
const serverDefName = "<%= defaultName.replace("\"", "\\\"") %>";
const serverDefPhone = "<%= defaultPhone.replace("\"", "\\\"") %>";
const serverDefAddr1 = "<%= defaultAddr1.replace("\"", "\\\"") %>";
const serverDefAddr2 = "<%= defaultAddr2.replace("\"", "\\\"") %>";
const serverDefReq = "<%= defaultReq.replace("\"", "\\\"") %>";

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

function selectPaymentMethod(method) {
    document.getElementById('payment_method_input').value = method;

    const cardBtn = document.getElementById('methodCardBtn');
    const kakaoBtn = document.getElementById('methodKakaoBtn');
    const naverBtn = document.getElementById('methodNaverBtn');
    const guideBox = document.getElementById('payMethodGuideBox');
    const submitBtn = document.getElementById('mainPaySubmitBtn');

    cardBtn.className = 'pay-method-item';
    kakaoBtn.className = 'pay-method-item';
    naverBtn.className = 'pay-method-item';

    if (method === 'CARD') {
        cardBtn.classList.add('active-card');
        guideBox.innerHTML = '💳 <strong>신용/체크카드 앱카드 간편결제:</strong> 전 카드사 2~6개월 무이자 할부 지원 및 원클릭 PIN 번호 결제가 진행됩니다.';
        submitBtn.style.background = '#00c4c4';
        submitBtn.style.color = '#fff';
        submitBtn.innerHTML = '💳 ' + formattedAmount + '원 신용/체크카드 결제하기';
    } else if (method === 'KAKAOPAY') {
        kakaoBtn.classList.add('active-kakao');
        guideBox.innerHTML = '💬 <strong>카카오페이 (PortOne 연동):</strong> 실제 포트원 카카오페이 테스트 결제창을 통해 카톡/QR 결제를 진행합니다.';
        submitBtn.style.background = '#FEE500';
        submitBtn.style.color = '#191919';
        submitBtn.innerHTML = '💬 ' + formattedAmount + '원 카카오페이로 결제하기';
    } else if (method === 'NAVERPAY') {
        naverBtn.classList.add('active-naver');
        guideBox.innerHTML = '🟩 <strong>네이버페이 간편결제:</strong> N Pay 머니·포인트 사용이 가능하며 결제 금액의 <strong>1% (<%= nf.format(npayPoint) %>원)</strong>가 추가 적립됩니다.';
        submitBtn.style.background = '#03C75A';
        submitBtn.style.color = '#fff';
        submitBtn.innerHTML = 'N Pay ' + formattedAmount + '원 네이버페이로 결제하기';
    }
}

function prepareAndValidateOrder() {
    const rName = document.getElementById('receiver_name').value.trim();
    const rPhone = document.getElementById('receiver_phone').value.trim();
    const baseAddr = document.getElementById('base_address').value.trim();
    const detailAddr = document.getElementById('detail_address').value.trim();

    if (!rName || !rPhone || !baseAddr) {
        alert('수령인 이름, 연락처, 배송지 주소를 모두 입력해 주세요.');
        return false;
    }

    const unchecked = document.querySelectorAll('.term-chk:not(:checked)');
    if (unchecked.length > 0) {
        alert('결제를 진행하려면 우측의 필수 약관에 모두 동의해 주세요.');
        return false;
    }

    const memoSel = document.getElementById('delivery_memo_select').value;
    const memoText = (memoSel === 'DIRECT') 
                   ? document.getElementById('custom_memo_input').value.trim() 
                   : memoSel;

    let fullAddr = baseAddr;
    if (detailAddr) fullAddr += " " + detailAddr;
    if (memoText) fullAddr += " [배송메모: " + memoText + "]";

    document.getElementById('final_combined_address').value = fullAddr;

    // 주문 시 입력한 배송지를 다음 주문을 위해 기본 배송지로도 자동 백업(아직 기본배송지가 없을 경우)
    if (!localStorage.getItem('sml_default_shipping_addr')) {
        localStorage.setItem('sml_default_shipping_addr', JSON.stringify({
            name: rName, phone: rPhone, addr1: baseAddr, addr2: detailAddr, req: memoText
        }));
    }
    return true;
}

function startPaymentByMethod() {
    if (!prepareAndValidateOrder()) return;

    const rName = document.getElementById('receiver_name').value.trim();
    const rPhone = document.getElementById('receiver_phone').value.trim();
    const fullAddr = document.getElementById('final_combined_address').value;
    const method = document.getElementById('payment_method_input').value;

    if (method === 'CARD') {
        document.getElementById('cardPgModal').classList.add('active');
    } else if (method === 'NAVERPAY') {
        document.getElementById('naverPgModal').classList.add('active');
    } else if (method === 'KAKAOPAY') {
        requestKakaoPayPortOne(rName, rPhone, fullAddr);
    }
}

function closePgModals() {
    document.getElementById('cardPgModal').classList.remove('active');
    document.getElementById('naverPgModal').classList.remove('active');
}

function confirmCardPayment() {
    const pin = document.getElementById('card_pin_pw').value.trim();
    if (pin.length < 4) {
        alert('간편결제 비밀번호를 입력해 주세요.');
        return;
    }
    const cardCo = document.getElementById('card_company').value;
    const inst = document.getElementById('card_installment').value;
    document.getElementById('payment_method_input').value = 'CARD (' + cardCo + '/' + inst + ')';
    document.getElementById('payment_status').value = 'SUCCESS';
    document.getElementById('orderForm').submit();
}

function confirmNaverPayment() {
    const pin = document.getElementById('npay_pin_pw').value.trim();
    if (pin.length < 4) {
        alert('네이버페이 결제 비밀번호를 입력해 주세요.');
        return;
    }
    const sub = document.getElementById('npay_sub_method').value;
    document.getElementById('payment_method_input').value = 'NAVERPAY (' + sub + ')';
    document.getElementById('payment_status').value = 'SUCCESS';
    document.getElementById('orderForm').submit();
}

function requestKakaoPayPortOne(rName, rPhone, rAddr) {
    if (!window.IMP) {
        alert('포트원 SDK를 불러오지 못했습니다.');
        return;
    }

    const IMP = window.IMP;
    IMP.init(PORTONE_IMP_CODE);

    IMP.request_pay({
        pg: "kakaopay.TC0ONETIME",
        pay_method: "card",
        merchant_uid: "order_" + new Date().getTime(),
        name: "<%= p.getTitle().replace("\"", "\\\"").replace("\n", " ").replace("\r", "") %>",
        amount: totalPayAmount,
        buyer_email: "<%= defaultEmail %>",
        buyer_name: rName,
        buyer_tel: rPhone,
        buyer_addr: rAddr
    }, function (rsp) {
        if (rsp.success) {
            document.getElementById('payment_method_input').value = 'KAKAOPAY';
            document.getElementById('payment_status').value = 'SUCCESS';
            document.getElementById('orderForm').submit();
        } else {
            alert("카카오페이 결제가 취소되었거나 실패했습니다: " + rsp.error_msg);
        }
    });
}
</script>
</body>
</html>