function toggleSmlNotiDropdown(e) {
    e.stopPropagation();
    const box = document.getElementById('smlNotiDropdown');
    if (box) box.classList.toggle('active');
}

function getNotiCurCount() {
    const titleCnt = document.getElementById('smlNotiTitleCount');
    return parseInt(titleCnt ? titleCnt.textContent : '0', 10) || 0;
}
function getNotiKey(prefix) {
    const wrap = document.getElementById('smlNotiWrapper');
    const uid = (wrap && wrap.dataset.uid) ? wrap.dataset.uid : 'guest';
    return prefix + '_' + uid;
}

function markAllNotiRead(e) {
    e.stopPropagation();
    const badge = document.getElementById('smlNotiBadge');
    if (badge) badge.style.display = 'none';
	localStorage.setItem(getNotiKey('sml_noti_read_cnt'), String(getNotiCurCount()));
}	
	document.addEventListener('click', (e) => {
    const wrap = document.getElementById('smlNotiWrapper');
    const box = document.getElementById('smlNotiDropdown');
    if (wrap && box && !wrap.contains(e.target)) {
        box.classList.remove('active');
    }
});

function closeSmlNotiDropdown(e) {
    e.stopPropagation();
    const box = document.getElementById('smlNotiDropdown');
    if (box) box.classList.remove('active');
}

function clearAllNoti(e) {
    e.stopPropagation();
    const listBox = document.getElementById('smlNotiListBox') || document.querySelector('.noti-list-scroll');
    const badge = document.getElementById('smlNotiBadge');
    const titleCnt = document.getElementById('smlNotiTitleCount');

    if (listBox) {
        listBox.innerHTML = '<div class="noti-empty">새로운 알림이 없습니다.</div>';
    }
    if (badge) badge.style.display = 'none';
    if (titleCnt) titleCnt.textContent = '0';

    // 새로고침해도 삭제 상태 유지
	localStorage.setItem(getNotiKey('sml_noti_cleared_cnt'), String(getNotiCurCount()));
}

// 페이지 열릴 때 이미 전체삭제를 눌렀었다면 비워두기
window.addEventListener('DOMContentLoaded', () => {
    const curCnt = getNotiCurCount();
    const readKey = getNotiKey('sml_noti_read_cnt');
    const savedReadCnt = parseInt(localStorage.getItem(readKey) || '0', 10);

    if (savedReadCnt > 0 && savedReadCnt >= curCnt) {
        const badge = document.getElementById('smlNotiBadge');
        if (badge) badge.style.display = 'none';
        if (savedReadCnt > curCnt) {
            localStorage.setItem(readKey, String(curCnt));
        }
    }

	const clearedCnt = parseInt(localStorage.getItem(getNotiKey('sml_noti_cleared_cnt')) || '0', 10);
	if (clearedCnt > 0 && clearedCnt >= curCnt) {
	    const listBox = document.getElementById('smlNotiListBox') || document.querySelector('.noti-list-scroll');
	    const badge = document.getElementById('smlNotiBadge');
	    const titleCnt = document.getElementById('smlNotiTitleCount');
	    if (listBox) listBox.innerHTML = '<div class="noti-empty">새로운 알림이 없습니다.</div>';
	    if (badge) badge.style.display = 'none';
	    if (titleCnt) titleCnt.textContent = '0';
	}
});

const notificationActions = {
    toggle: toggleSmlNotiDropdown,
    'read-all': markAllNotiRead,
    'clear-all': clearAllNoti,
    close: closeSmlNotiDropdown
};
document.querySelectorAll('#smlNotiWrapper [data-noti-action]').forEach(el => {
    el.addEventListener('click', notificationActions[el.dataset.notiAction]);
});
