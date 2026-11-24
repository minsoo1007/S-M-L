<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <title>회원가입 - S-M-L</title>
    <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css" />
    <link rel="stylesheet" href="wadiz_style.css">
    <script src="//t1.daumcdn.net/mapjsapi/bundle/postcode/prod/postcode.v2.js"></script>
</head>
<body class="auth-page-body">
<div class="join-card">
    <a href="Main.wa" class="logo">S-M-L 회원가입</a>
    <p class="sub">새로운 프로젝트의 서포터 또는 메이커가 되어보세요!</p>

    <form action="JoinAction.wa" method="post" onsubmit="return validateJoin();">
        <label>아이디 *</label>
        <div class="addr-row" style="margin-bottom:4px;">
            <input type="text" name="userId" id="userId" placeholder="4자 이상 영문 또는 숫자" oninput="resetIdCheck()" required>
            <button type="button" class="btn-addr" onclick="checkDuplicateId()">중복 확인</button>
        </div>
        <div id="idCheckMsg" style="font-size:12px; font-weight:700; min-height:16px;"></div>

        <div style="display:grid; grid-template-columns: 1fr 1fr; gap:10px;">
            <div>
                <label>비밀번호 *</label>
                <input type="password" name="password" id="pw1" placeholder="비밀번호 입력" oninput="checkPwMatch()" required>
            </div>
            <div>
                <label>비밀번호 확인 *</label>
                <input type="password" id="pw2" placeholder="비밀번호 재입력" oninput="checkPwMatch()" required>
            </div>
        </div>
        <div id="pwCheckMsg" style="font-size:12px; font-weight:700; min-height:14px; margin-top:4px;"></div>

        <div style="display:grid; grid-template-columns: 1fr 1fr; gap:10px;">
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
        <div style="display:flex; align-items:center; gap:6px;">
            <input type="text" id="join_email_id" placeholder="이메일 아이디" style="flex:1; margin:0;" required>
            <span style="font-weight:800; color:#495057;">@</span>
            <select id="join_email_domain" onchange="toggleCustomDomain('join')" style="flex:1; margin:0;">
                <option value="gmail.com">gmail.com</option>
                <option value="naver.com">naver.com</option>
                <option value="outlook.com">outlook.com</option>
                <option value="daum.net">daum.net</option>
                <option value="kakao.com">kakao.com</option>
                <option value="DIRECT">직접 입력</option>
            </select>
        </div>
        <input type="text" id="join_email_custom" placeholder="도메인 직접 입력 (예: company.co.kr)" style="display:none; margin-top:6px;">

        <label>휴대폰 번호 (주문서 자동 연동) *</label>
        <input type="hidden" name="phone" id="join_phone">
        <div style="display:flex; align-items:center; gap:6px;">
            <input type="text" value="010" readonly style="width:72px; text-align:center; background:#f1f3f5; color:#495057; font-weight:700; margin:0;">
            <span style="font-weight:800; color:#868e96;">-</span>
            <input type="text" id="join_phone_mid" inputmode="numeric" maxlength="4" placeholder="0000"
                   oninput="onlyNum4(this, 'join_phone_last')" style="flex:1; text-align:center; margin:0;" required>
            <span style="font-weight:800; color:#868e96;">-</span>
            <input type="text" id="join_phone_last" inputmode="numeric" maxlength="4" placeholder="0000"
                   oninput="onlyNum4(this, null)" style="flex:1; text-align:center; margin:0;" required>
        </div>

        <label>기본 배송지 주소 (주문서 자동 연동)</label>
        <div class="addr-row">
            <input type="text" name="address" id="address" placeholder="주소 검색 버튼을 눌러주세요" required>
            <button type="button" class="btn-addr" onclick="findAddr()">주소 검색</button>
        </div>

        <button type="submit" class="btn-submit" style="margin-top:22px;">가입 완료하기</button>
    </form>

    <div class="bottom-link">
        이미 계정이 있으신가요? <a href="Login.wa">로그인하러 가기 →</a>
    </div>
</div>

<script>
let isIdChecked = false;

function onlyNum4(el, nextId) {
    el.value = el.value.replace(/[^0-9]/g, '').slice(0, 4);
    if (nextId && el.value.length === 4) {
        const nextEl = document.getElementById(nextId);
        if (nextEl) nextEl.focus();
    }
}

function toggleCustomDomain(prefix) {
    const sel = document.getElementById(prefix + '_email_domain');
    const custom = document.getElementById(prefix + '_email_custom');
    if (sel.value === 'DIRECT') {
        custom.style.display = 'block';
        custom.required = true;
        custom.focus();
    } else {
        custom.style.display = 'none';
        custom.required = false;
        custom.value = '';
    }
}

function resetIdCheck() {
    isIdChecked = false;
    document.getElementById('idCheckMsg').textContent = '';
}

function checkDuplicateId() {
    const idInput = document.getElementById('userId');
    const userId = idInput.value.trim();
    const msg = document.getElementById('idCheckMsg');

    if (userId.length < 4) {
        msg.style.color = '#e03131';
        msg.textContent = '⚠️ 아이디는 4자 이상 입력해 주세요.';
        idInput.focus();
        return;
    }

    fetch('JoinAction.wa?mode=checkId&userId=' + encodeURIComponent(userId), {
        method: 'POST'
    })
    .then(r => r.text())
    .then(data => {
        if (data.trim() === 'AVAILABLE') {
            isIdChecked = true;
            msg.style.color = '#0ca678';
            msg.textContent = '✅ 사용 가능한 아이디입니다.';
        } else {
            isIdChecked = false;
            msg.style.color = '#e03131';
            msg.textContent = '❌ 이미 사용 중인 아이디입니다. 다른 아이디를 입력해 주세요.';
        }
    });
}

function checkPwMatch() {
    const pw1 = document.getElementById('pw1').value;
    const pw2 = document.getElementById('pw2').value;
    const msg = document.getElementById('pwCheckMsg');

    if (!pw2) {
        msg.textContent = '';
        return;
    }
    if (pw1 === pw2) {
        msg.style.color = '#0ca678';
        msg.textContent = '✅ 비밀번호가 일치합니다.';
    } else {
        msg.style.color = '#e03131';
        msg.textContent = '❌ 비밀번호가 일치하지 않습니다.';
    }
}

function findAddr() {
    new daum.Postcode({
        oncomplete: function(data) {
            document.getElementById('address').value = "(" + data.zonecode + ") " + data.roadAddress + " ";
            document.getElementById('address').focus();
        }
    }).open();
}

function validateJoin() {
    const id = document.getElementById('userId').value.trim();
    const pw1 = document.getElementById('pw1').value;
    const pw2 = document.getElementById('pw2').value;

    if (id.length < 4) {
        alert('아이디는 4자 이상 입력해 주세요.');
        return false;
    }
    if (!isIdChecked) {
        alert('아이디 [중복 확인] 버튼을 눌러 중복 여부를 확인해 주세요.');
        return false;
    }
    if (pw1 !== pw2) {
        alert('비밀번호와 비밀번호 확인이 일치하지 않습니다.');
        return false;
    }

    // 이메일 조합
    const emailId = document.getElementById('join_email_id').value.trim();
    const selDomain = document.getElementById('join_email_domain').value;
    const domain = (selDomain === 'DIRECT')
        ? document.getElementById('join_email_custom').value.trim()
        : selDomain;

    if (!emailId || !domain || !domain.includes('.')) {
        alert('올바른 이메일 주소를 입력해 주세요.');
        return false;
    }
    document.getElementById('join_email').value = emailId + '@' + domain;

    // 전화번호 조합 (010-XXXX-XXXX)
    const mid = document.getElementById('join_phone_mid').value.trim();
    const last = document.getElementById('join_phone_last').value.trim();
    if (mid.length !== 4 || last.length !== 4) {
        alert('휴대폰 번호는 010 뒤 4자리씩 숫자로 입력해 주세요.');
        return false;
    }
    document.getElementById('join_phone').value = '010-' + mid + '-' + last;

    return true;
}
</script>
<%@ include file="wadiz_footer.jsp" %>
</body>
</html>