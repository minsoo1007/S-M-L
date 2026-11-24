window.addEventListener('DOMContentLoaded', () => {
    const container = document.getElementById('mypageContainer');
    const initialTab = container?.dataset.initialTab || 'orders';
    const userEmail = container?.dataset.userEmail || '';
    const userPhone = container?.dataset.userPhone || '';
    const savedDefPhone = container?.dataset.savedDefPhone || '';

    if (window.location.hash === '#defaultAddressSection') {
        switchMyTab('shipping');
    } else {
        switchMyTab(initialTab);
    }
    loadMyWatchHistory();

    // localStorage에 저장된 상세 배송지 복원
    try {
        const saved = JSON.parse(localStorage.getItem('sml_default_shipping_addr') || 'null');
        if (saved) {
            if (saved.name && document.getElementById('def_name')) document.getElementById('def_name').value = saved.name;
            if (saved.phone && document.getElementById('def_phone')) document.getElementById('def_phone').value = saved.phone;
            if (saved.addr1 && document.getElementById('def_addr1')) document.getElementById('def_addr1').value = saved.addr1;
            if (saved.addr2 !== undefined && document.getElementById('def_addr2')) document.getElementById('def_addr2').value = saved.addr2;
            if (saved.req && document.getElementById('def_req')) document.getElementById('def_req').value = saved.req;
        }
    } catch (e) {}

    initEmailSplit('mp', userEmail);
    initPhoneSplit('mp', userPhone);
    const defPhoneEl = document.getElementById('def_phone');
    initPhoneSplit('def', defPhoneEl ? defPhoneEl.value : savedDefPhone);
});

function switchMyTab(tabName) {
    document.querySelectorAll('.mypage-tab-btn').forEach(btn => btn.classList.remove('active'));
    document.querySelectorAll('.mypage-tab-content').forEach(box => box.classList.remove('active'));

    const targetBtn = document.getElementById('btn-' + tabName);
    const targetBox = document.getElementById('tab-' + tabName);
    if (targetBtn && targetBox) {
        targetBtn.classList.add('active');
        targetBox.classList.add('active');

        const url = new URL(window.location.href);
        url.searchParams.set('tab', tabName);
        history.replaceState(null, '', url.toString());
    }
}

function findDefaultShippingAddr() {
    new daum.Postcode({
        oncomplete: function (data) {
            const road = data.roadAddress || data.jibunAddress;
            document.getElementById('def_addr1').value = '(' + data.zonecode + ') ' + road;
            document.getElementById('def_addr2').focus();
        }
    }).open();
}

function syncDefaultShippingToLocal() {
    const mid = document.getElementById('def_phone_mid').value.trim();
    const last = document.getElementById('def_phone_last').value.trim();
    if (mid.length !== 4 || last.length !== 4) {
        alert('수령인 연락처는 010 뒤 4자리씩 숫자로 입력해 주세요.');
        return false;
    }
    const fullPhone = '010-' + mid + '-' + last;
    document.getElementById('def_phone').value = fullPhone;

    const obj = {
        name: document.getElementById('def_name').value.trim(),
        phone: fullPhone,
        addr1: document.getElementById('def_addr1').value.trim(),
        addr2: document.getElementById('def_addr2').value.trim(),
        req: document.getElementById('def_req').value
    };
    localStorage.setItem('sml_default_shipping_addr', JSON.stringify(obj));
    return true;
}

function loadMyWatchHistory() {
    const grid = document.getElementById('mypageWatchGrid');
    const statEl = document.getElementById('watchCountStat');
    let list = [];
    try {
        list = JSON.parse(localStorage.getItem('sml_recent_projects') || '[]');
    } catch (e) {
        list = [];
    }

    if (statEl) statEl.textContent = list.length + '건';
    if (!grid) return;

    if (list.length === 0) {
        grid.style.display = 'block';
        grid.innerHTML = `
            <div class="panel mypage-empty-panel">
                아직 시청한 프로젝트 기록이 없습니다.<br>메인 페이지에서 관심 있는 프로젝트를 클릭해 보세요!<br><br>
                <a href="Main.wa" class="mypage-empty-link">프로젝트 구경하러 가기 →</a>
            </div>
        `;
        return;
    }

    grid.style.display = 'grid';
    grid.innerHTML = list.map(item => `
        <div class="card">
            <a href="Detail.wa?id=${item.id}">
                <img src="${item.thumb}" alt="${item.title}" class="watch-card-img" onerror="this.src='https://placehold.co/300x220/f1f3f5/adb5bd?text=S-M-L';">
                <div class="card-body">
                    <div class="watch-card-tag">최근 시청한 프로젝트</div>
                    <div class="card-title watch-card-title">${item.title}</div>
                    <div class="watch-card-rate">${item.rate ? item.rate + '% 달성' : '상세보기 →'}</div>
                </div>
            </a>
        </div>
    `).join('');
}

function clearMyWatchHistory() {
    if (confirm('나의 프로젝트 시청 기록을 모두 삭제하시겠습니까?')) {
        localStorage.removeItem('sml_recent_projects');
        loadMyWatchHistory();
    }
}

function findMyPageAddr() {
    new daum.Postcode({
        oncomplete: function (data) {
            document.getElementById('mp_address').value = '(' + data.zonecode + ') ' + data.roadAddress + ' ';
            document.getElementById('mp_address').focus();
        }
    }).open();
}

function validateProfileForm() {
    const pw1El = document.getElementById('mp_pw1');
    const pw2El = document.getElementById('mp_pw2');
    if (pw1El && pw2El && pw1El.value !== pw2El.value) {
        alert('새 비밀번호와 비밀번호 확인이 일치하지 않습니다.');
        return false;
    }

    const emailId = document.getElementById('mp_email_id').value.trim();
    const selDomain = document.getElementById('mp_email_domain').value;
    const domain = (selDomain === 'DIRECT')
        ? document.getElementById('mp_email_custom').value.trim()
        : selDomain;
    if (!emailId || !domain || !domain.includes('.')) {
        alert('올바른 이메일 주소를 입력해 주세요.');
        return false;
    }
    document.getElementById('mp_email').value = emailId + '@' + domain;

    const mid = document.getElementById('mp_phone_mid').value.trim();
    const last = document.getElementById('mp_phone_last').value.trim();
    if (mid.length !== 4 || last.length !== 4) {
        alert('연락처는 010 뒤 4자리씩 숫자로 입력해 주세요.');
        return false;
    }
    const fullPhone = '010-' + mid + '-' + last;
    document.getElementById('mp_phone').value = fullPhone;

    const addrObj = {
        name: document.getElementById('mp_name').value.trim(),
        phone: fullPhone,
        addr1: document.getElementById('mp_address').value.trim(),
        addr2: '',
        req: '문 앞에 놓아주세요'
    };
    localStorage.setItem('sml_default_shipping_addr', JSON.stringify(addrObj));
    return true;
}

function openRequestEditModal(id, title) {
    document.getElementById('req_edit_proj_id').value = id;
    document.getElementById('req_edit_target_title').textContent = '대상 프로젝트: ' + title;
    document.getElementById('req_edit_reason').value = '';
    document.getElementById('requestEditModal').classList.add('active');
}

function openApplyEditModal(id, title, coreMsg, targetAmt, totalAmt, endDateStr, remDay) {
    document.getElementById('apply_proj_id').value = id;
    document.getElementById('apply_proj_title').value = title;
    document.getElementById('apply_proj_core').value = coreMsg;
    document.getElementById('apply_proj_target').value = targetAmt;
    document.getElementById('apply_proj_total').value = totalAmt;
    document.getElementById('apply_proj_end_date').value = endDateStr;
    document.getElementById('apply_proj_rem_day').value = remDay;
    document.getElementById('applyEditModal').classList.add('active');
}

function closeModalById(id) {
    const el = document.getElementById(id);
    if (el) el.classList.remove('active');
}

function syncDaysFromEndDate() {
    const val = document.getElementById('apply_proj_end_date').value;
    if (!val) return;
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    const target = new Date(val + 'T00:00:00');
    const diffDays = Math.max(0, Math.round((target - today) / (1000 * 60 * 60 * 24)));
    document.getElementById('apply_proj_rem_day').value = diffDays;
}

function syncEndDateFromDays() {
    const days = parseInt(document.getElementById('apply_proj_rem_day').value || '0', 10);
    const d = new Date();
    d.setDate(d.getDate() + Math.max(0, days));
    const yyyy = d.getFullYear();
    const mm = String(d.getMonth() + 1).padStart(2, '0');
    const dd = String(d.getDate()).padStart(2, '0');
    document.getElementById('apply_proj_end_date').value = yyyy + '-' + mm + '-' + dd;
}

function confirmCancelProject(form) {
    const reason = prompt('관리자에게 전달할 프로젝트 취소 사유를 입력해 주세요:', '일정 및 제작 사정으로 인한 프로젝트 취소 요청');
    if (reason === null) return false;
    form.querySelector('input[name="cancel_reason"]').value = reason.trim();
    return true;
}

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
    if (!sel || !custom) return;
    if (sel.value === 'DIRECT') {
        custom.style.display = 'block';
        custom.required = true;
    } else {
        custom.style.display = 'none';
        custom.required = false;
        custom.value = '';
    }
}

function initEmailSplit(prefix, fullEmail) {
    const idEl = document.getElementById(prefix + '_email_id');
    const domEl = document.getElementById(prefix + '_email_domain');
    const cusEl = document.getElementById(prefix + '_email_custom');
    if (!idEl || !domEl || !fullEmail || !fullEmail.includes('@')) return;

    const parts = fullEmail.split('@');
    idEl.value = parts[0];
    const domain = parts[1].toLowerCase();
    const options = Array.from(domEl.options).map(o => o.value);
    if (options.includes(domain)) {
        domEl.value = domain;
        toggleCustomDomain(prefix);
    } else {
        domEl.value = 'DIRECT';
        toggleCustomDomain(prefix);
        cusEl.value = domain;
    }
}

function initPhoneSplit(prefix, fullPhone) {
    const midEl = document.getElementById(prefix + '_phone_mid');
    const lastEl = document.getElementById(prefix + '_phone_last');
    if (!midEl || !lastEl || !fullPhone) return;

    const digits = fullPhone.replace(/[^0-9]/g, '');
    if (digits.length >= 11) {
        midEl.value = digits.slice(3, 7);
        lastEl.value = digits.slice(7, 11);
    } else if (digits.length === 10) {
        midEl.value = digits.slice(3, 6);
        lastEl.value = digits.slice(6, 10);
    }
}