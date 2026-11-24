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
        oncomplete: function (data) {
            document.getElementById('address').value = '(' + data.zonecode + ') ' + data.roadAddress + ' ';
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