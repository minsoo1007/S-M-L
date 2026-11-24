<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <title>회원가입 - S-M-L</title>
    <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css" />
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/wadiz_style.css">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/member_mypage.css?v=2">
    <script src="//t1.daumcdn.net/mapjsapi/bundle/postcode/prod/postcode.v2.js"></script>
</head>
<body class="auth-page-body">
<div class="join-card">
    <a href="Main.wa" class="logo">S-M-L 회원가입</a>
    <p class="sub">새로운 프로젝트의 서포터 또는 메이커가 되어보세요!</p>

    <form action="JoinAction.wa" method="post" onsubmit="return validateJoin();">
        <label>아이디 *</label>
        <div class="addr-row join-id-row">
            <input type="text" name="userId" id="userId" placeholder="4자 이상 영문 또는 숫자" oninput="resetIdCheck()" required>
            <button type="button" class="btn-addr" onclick="checkDuplicateId()">중복 확인</button>
        </div>
        <div id="idCheckMsg" class="join-check-msg"></div>

        <div class="join-two-col">
            <div>
                <label>비밀번호 *</label>
                <input type="password" name="password" id="pw1" placeholder="비밀번호 입력" oninput="checkPwMatch()" required>
            </div>
            <div>
                <label>비밀번호 확인 *</label>
                <input type="password" id="pw2" placeholder="비밀번호 재입력" oninput="checkPwMatch()" required>
            </div>
        </div>
        <div id="pwCheckMsg" class="join-pw-msg"></div>

        <div class="join-two-col">
            <div>
                <label>이름(닉네임) *</label>
                <input type="text" name="name" placeholder="예: 홍길동" required>
            </div>
            <div>
                <label>회원 유형 선택</label>
                <select name="role">
                    <option value="SUPPORTER">🙋‍♂️ 일반 서포터</option>
                    <option value="MAKER">🛠️ 판매자 메이커</option>
                </select>
            </div>
        </div>

        <label>이메일 *</label>
        <input type="hidden" name="email" id="join_email">
        <div class="join-inline-row">
            <input type="text" id="join_email_id" placeholder="이메일 아이디" class="join-flex-input" required>
            <span class="join-email-at">@</span>
            <select id="join_email_domain" onchange="toggleCustomDomain('join')" class="join-flex-input">
                <option value="gmail.com">gmail.com</option>
                <option value="naver.com">naver.com</option>
                <option value="outlook.com">outlook.com</option>
                <option value="daum.net">daum.net</option>
                <option value="kakao.com">kakao.com</option>
                <option value="DIRECT">직접 입력</option>
            </select>
        </div>
        <input type="text" id="join_email_custom" placeholder="도메인 직접 입력 (예: company.co.kr)" class="join-email-custom">

        <label>휴대폰 번호 (주문서 자동 연동) *</label>
        <input type="hidden" name="phone" id="join_phone">
        <div class="join-inline-row">
            <input type="text" value="010" readonly class="join-phone-prefix">
            <span class="join-phone-dash">-</span>
            <input type="text" id="join_phone_mid" inputmode="numeric" maxlength="4" placeholder="0000"
                   oninput="onlyNum4(this, 'join_phone_last')" class="join-phone-input" required>
            <span class="join-phone-dash">-</span>
            <input type="text" id="join_phone_last" inputmode="numeric" maxlength="4" placeholder="0000"
                   oninput="onlyNum4(this, null)" class="join-phone-input" required>
        </div>

        <label>기본 배송지 주소 (주문서 자동 연동)</label>
        <div class="addr-row">
            <input type="text" name="address" id="address" placeholder="주소 검색 버튼을 눌러주세요" required>
            <button type="button" class="btn-addr" onclick="findAddr()">주소 검색</button>
        </div>

        <button type="submit" class="btn-submit btn-submit--join">가입 완료하기</button>
    </form>

    <div class="bottom-link">
        이미 계정이 있으신가요? <a href="Login.wa">로그인하러 가기 →</a>
    </div>
</div>

<%@ include file="wadiz_footer.jsp" %>
<script src="<%= request.getContextPath() %>/js/wadiz_join.js?v=1" defer></script>
</body>
</html>