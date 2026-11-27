const INITIAL_TAB = document.body.dataset.initialTab;
const INITIAL_SUB = document.body.dataset.initialSub;

const DEFAULT_SUB = {
    projects: 'proj-1',
    finance: 'fin-1',
    crm: 'crm-1',
    cs: 'cs-1',
    dashboard: 'dash-1',
    system: 'sys-1'
};

window.addEventListener('DOMContentLoaded', () => {
    let tab = INITIAL_TAB;
    if (tab === 'settlement' || tab === 'orders') tab = 'finance';
    if (!DEFAULT_SUB[tab]) tab = 'dashboard';
    const oldPerformanceLink = tab === 'dashboard' && INITIAL_SUB === 'dash-2'
        && window.location.hash === '#project-performance';
    const sub = oldPerformanceLink ? 'dash-3' : INITIAL_SUB || DEFAULT_SUB[tab];
    switchTab(tab, sub);

    const supporterSearch = document.getElementById('supporter-search');
    const withdrawnSearchLink = document.getElementById('withdrawn-search-link');
    if (supporterSearch && withdrawnSearchLink) {
        const updateWithdrawnLink = () => {
            const url = new URL(withdrawnSearchLink.href);
            const keyword = supporterSearch.value.trim();
            if (keyword) url.searchParams.set('withdrawnKeyword', keyword);
            else url.searchParams.delete('withdrawnKeyword');
            withdrawnSearchLink.href = url.toString();
        };
        supporterSearch.addEventListener('input', updateWithdrawnLink);
        updateWithdrawnLink();
    }
});

function switchTab(tab, sub) {
    document.querySelectorAll('.adm-nav-btn').forEach(el => el.classList.remove('active'));
    document.querySelectorAll('.adm-section').forEach(el => el.classList.remove('active'));

    const nav = document.getElementById('nav-' + tab);
    const sec = document.getElementById('sec-' + tab);
    if (nav) nav.classList.add('active');
    if (sec) sec.classList.add('active');

    updateContextAiBar(tab);
    switchSub(tab, sub || DEFAULT_SUB[tab]);
}

function updateContextAiBar(tab) {
    const bar = document.getElementById('admContextAiBar');
    if (!bar) return;

    const labels = {
        projects: '프로젝트 심사 · AI 퀵 액션',
        finance: '재무 · 결제 · AI 일괄 처리',
        cs: '게시판 · CS · AI 자동 답변',
        dashboard: '종합 브리핑 · 빠른 내보내기'
    };

    let visibleCount = 0;
    bar.querySelectorAll('.adm-ctx-btn').forEach(btn => {
        const tabs = (btn.getAttribute('data-tabs') || '').split(',');
        if (tabs.includes(tab)) {
            btn.style.display = '';
            visibleCount++;
        } else {
            btn.style.display = 'none';
        }
    });

    const labelEl = document.getElementById('admContextAiLabel');
    if (labelEl && labels[tab]) labelEl.textContent = labels[tab];
    bar.style.display = visibleCount > 0 ? 'flex' : 'none';
}

function switchSub(tab, subId) {
    const sec = document.getElementById('sec-' + tab);
    if (!sec) return;
    if (tab === 'finance' && subId === 'fin-2') subId = 'fin-1';
    sec.querySelectorAll('.adm-sub-btn').forEach(el => {
        el.classList.remove('active');
        el.removeAttribute('aria-current');
    });
    sec.querySelectorAll('.adm-sub-panel').forEach(el => el.classList.remove('active'));

    const btn = document.getElementById('subbtn-' + subId);
    const panel = document.getElementById('sub-' + subId);
    if (btn) {
        btn.classList.add('active');
        btn.setAttribute('aria-current', 'page');
    }
    if (panel) panel.classList.add('active');

    const url = new URL(window.location.href);
    url.searchParams.set('tab', tab);
    url.searchParams.set('sub', subId);
    if (url.hash === '#project-performance') url.hash = '';
    if (subId !== 'crm-5') {
        url.searchParams.delete('withdrawnKeyword');
        url.searchParams.delete('withdrawnPage');
    }
    history.replaceState(null, '', url.toString());

    if (tab === 'dashboard' && panel && window.AdminDashboardCharts) window.AdminDashboardCharts.render(panel);
    if (subId === 'fin-3' && window.AdminPurchaseHistory) window.AdminPurchaseHistory.activate();
    if (subId === 'fin-1' && window.AdminSettlementList) window.AdminSettlementList.activate();
}

function filterTable(tableId, keyword) {
    const kw = (keyword || '').trim().toLowerCase();
    const tbl = document.getElementById(tableId);
    if (!tbl) return;
    tbl.querySelectorAll('tbody tr').forEach(tr => {
        tr.style.display = tr.textContent.toLowerCase().includes(kw) ? '' : 'none';
    });
}

function toggleAllProjCheck(master) {
    const checked = master.checked;
    document.querySelectorAll('#tbl-proj-1 tbody tr.proj-main-row').forEach(tr => {
        if (tr.style.display === 'none') return; // 필터로 숨겨진 행은 제외
        const chk = tr.querySelector('.proj-row-chk');
        if (chk) chk.checked = checked;
    });
    updateBulkSelectionCount();
}

function updateBulkSelectionCount() {
    const checkedList = document.querySelectorAll('#tbl-proj-1 tbody tr.proj-main-row .proj-row-chk:checked');
    const el = document.getElementById('projSelectedCount');
    if (el) el.textContent = '(선택 ' + checkedList.length + '건)';
}

async function runBulkReview(type) {
    const checkedBoxes = Array.from(document.querySelectorAll('#tbl-proj-1 tbody tr.proj-main-row .proj-row-chk:checked'))
        .filter(chk => chk.closest('tr').style.display !== 'none');

    if (checkedBoxes.length === 0) {
        alert('먼저 일괄 처리할 프로젝트를 체크박스로 선택해 주세요.');
        return;
    }

    let rejectReason = '';
    if (type === 'APPROVE') {
        if (!confirm('선택한 ' + checkedBoxes.length + '건의 프로젝트를 모두 승인 처리할까요?\n(수정/취소 요청 건은 기존 결제 자동 환불 및 알림이 함께 발송됩니다.)')) {
            return;
        }
    } else {
        const input = prompt('선택한 ' + checkedBoxes.length + '건에 적용할 공통 반려 사유를 입력해 주세요:', '운영 기준 검토 결과 보완이 필요하여 반려되었습니다.');
        if (input === null) return;
        rejectReason = input.trim();
        if (!rejectReason) {
            alert('반려 사유를 입력해 주세요.');
            return;
        }
    }

    for (const chk of checkedBoxes) {
        const pid = chk.value;
        const reqKey = chk.getAttribute('data-req') || 'NEW';
        const params = new URLSearchParams();
        params.append('tab', 'projects');
        params.append('sub', 'proj-1');
        params.append('filter', 'ALL');
        params.append('productId', pid);

        if (type === 'APPROVE') {
            if (reqKey === 'EDIT') {
                params.append('cmd', 'EDIT_APPROVE');
            } else if (reqKey === 'CANCEL') {
                params.append('cmd', 'CANCEL_APPROVE');
            } else {
                params.append('cmd', 'PROJECT_STATUS');
                params.append('action', 'APPROVED');
            }
        } else {
            params.append('rejectReason', rejectReason);
            if (reqKey === 'EDIT') {
                params.append('cmd', 'EDIT_REJECT');
            } else if (reqKey === 'CANCEL') {
                params.append('cmd', 'CANCEL_REJECT');
            } else {
                params.append('cmd', 'PROJECT_STATUS');
                params.append('action', 'REJECTED');
            }
        }

        await fetch('AdminStatusAction.wa', {
            method: 'POST',
            headers: { 'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8' },
            body: params.toString()
        });
    }

    alert('선택한 ' + checkedBoxes.length + '건의 일괄 ' + (type === 'APPROVE' ? '승인' : '반려') + ' 처리가 완료되었습니다.');
    location.reload();
}

function resetProjFilters() {
    document.getElementById('projSearchInput').value = '';
    document.getElementById('projDateFrom').value = '';
    document.getElementById('projDateTo').value = '';
    document.getElementById('projCategoryFilter').value = '';
    document.getElementById('projReqFilter').value = '';
    document.getElementById('projStateFilter').value = '';
    document.getElementById('projSortFilter').value = 'DATE_DESC';
    applyProjFilters();
}

function applyProjFilters() {
    const kw = (document.getElementById('projSearchInput')?.value || '').trim().toLowerCase();
    const dateFrom = (document.getElementById('projDateFrom')?.value || '').trim();
    const dateTo = (document.getElementById('projDateTo')?.value || '').trim();
    const cat = (document.getElementById('projCategoryFilter')?.value || '').trim();
    const req = (document.getElementById('projReqFilter')?.value || '').trim();
    const st = (document.getElementById('projStateFilter')?.value || '').trim();
    const sortBy = (document.getElementById('projSortFilter')?.value || 'DATE_DESC');

    const tbody = document.querySelector('#tbl-proj-1 tbody');
    if (!tbody) return;

    const mainRows = Array.from(tbody.querySelectorAll('tr.proj-main-row'));

    // 1) 정렬
    mainRows.sort((a, b) => {
        const idA = parseInt(a.getAttribute('data-pid') || '0', 10);
        const idB = parseInt(b.getAttribute('data-pid') || '0', 10);
        const dA = a.getAttribute('data-date') || '';
        const dB = b.getAttribute('data-date') || '';

        if (sortBy === 'DATE_ASC') return dA.localeCompare(dB) || (idA - idB);
        if (sortBy === 'ID_DESC') return idB - idA;
        if (sortBy === 'ID_ASC') return idA - idB;
        if (sortBy === 'WAIT_FIRST') {
            const wA = a.getAttribute('data-state') === '승인 대기' ? 0 : 1;
            const wB = b.getAttribute('data-state') === '승인 대기' ? 0 : 1;
            return (wA - wB) || dB.localeCompare(dA) || (idB - idA);
        }
        return dB.localeCompare(dA) || (idB - idA); // 기본값: DATE_DESC (날짜 최신순)
    });

    // 2) 필터링 및 이력 행 함께 재배치
    let visibleCnt = 0;
    mainRows.forEach(tr => {
        const pid = tr.getAttribute('data-pid');
        const rowDate = (tr.getAttribute('data-date') || '').slice(0, 10); // YYYY-MM-DD

        const matchKw = !kw || (tr.getAttribute('data-search') || '').includes(kw);
        const matchDate = (!dateFrom || (rowDate && rowDate >= dateFrom))
                       && (!dateTo || (rowDate && rowDate <= dateTo));
        const matchCat = !cat || (tr.getAttribute('data-category') || '') === cat;
        const matchReq = !req || (tr.getAttribute('data-req') || '') === req;
        const matchSt = !st || (tr.getAttribute('data-state') || '') === st;

        const show = matchKw && matchDate && matchCat && matchReq && matchSt;
        tr.style.display = show ? '' : 'none';
        if (show) visibleCnt++;

        tbody.appendChild(tr);
        tbody.querySelectorAll('tr.proj-hist-row-' + pid).forEach(hRow => {
            hRow.style.display = 'none';
            tbody.appendChild(hRow);
        });
    });

    const cntEl = document.getElementById('projResultCount');
    if (cntEl) cntEl.textContent = '프로젝트 ' + visibleCnt + '건';
}

function escapeHtml(str) {
    return String(str == null ? '' : str)
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;')
        .replace(/'/g, '&#39;');
}

function speakText(text) {
    const ttsChk = document.getElementById('ttsEnabledChk');
    if (!ttsChk || !ttsChk.checked) return;
    if (!('speechSynthesis' in window) || !text) return;

    window.speechSynthesis.cancel();
    const clean = String(text).replace(/[\*#`_~]/g, ' ').replace(/\s+/g, ' ').trim();
    const utter = new SpeechSynthesisUtterance(clean);
    utter.lang = 'ko-KR';
    utter.rate = 1.05;
    utter.pitch = 1.0;

    const voices = window.speechSynthesis.getVoices();
    const koVoice = voices.find(v => v.lang && v.lang.toLowerCase().includes('ko'));
    if (koVoice) utter.voice = koVoice;

    window.speechSynthesis.speak(utter);
}

function readDailyBriefing() {
    const items = document.querySelectorAll('#aiBriefingList li');
    if (!items.length) {
        speakText('현재 읽어드릴 운영 브리핑 내용이 없습니다.');
        return;
    }
    const lines = Array.from(items).map(li => li.textContent.trim());
    const fullText = '오늘의 운영 브리핑을 말씀드리겠습니다. ' + lines.join(' ');
    const box = document.getElementById('aiReplyBox');
    box.style.display = 'block';
    box.innerHTML = '<span class="adm-pill pill-purple adm-page-ai-pill">📢 음성 브리핑 재생 중</span>' + escapeHtml(fullText);

    const ttsChk = document.getElementById('ttsEnabledChk');
    if (ttsChk) ttsChk.checked = true;
    speakText(fullText);
}

function executeAiCommand(cmd, isDanger, btnEl) {
    if (cmd.startsWith('EXPORT_CSV:')) {
        const target = cmd.split(':')[1] || 'orders';
        speakText('요청하신 엑셀 파일 다운로드를 시작합니다.');
        window.location.href = 'Admin.wa?mode=exportCsv&target=' + encodeURIComponent(target);
        return;
    }

    if (isDanger && !confirm('환불은 서포터 결제 상태가 즉시 변경되는 중요 작업입니다. 정말 실행할까요?')) {
        return;
    }

    const box = document.getElementById('aiReplyBox');
    if (box) {
        box.style.display = 'block';
        box.innerHTML = '<i class="fa-solid fa-spinner fa-spin"></i> AI 무인 관제 작업을 실행 중입니다...';
    }

    let origHtml = '';
    if (btnEl) {
        origHtml = btnEl.innerHTML;
        btnEl.disabled = true;
        btnEl.innerHTML = '<i class="fa-solid fa-spinner fa-spin"></i> 처리 중...';
    }

    fetch('Admin.wa?mode=aiExec&cmd=' + encodeURIComponent(cmd), { method: 'POST' })
        .then(res => res.json())
        .then(res => {
            const msg = res.message || '처리가 완료되었습니다.';
            if (box) {
                box.style.display = 'block';
                box.innerHTML =
                    '<div class="adm-page-ai-result">' +
                    '<div><span class="adm-pill pill-ok adm-page-ai-pill">🤖 AI 실행 완료</span>' + escapeHtml(msg) + '</div>' +
                    '<button type="button" class="adm-btn adm-btn-sm adm-btn-blue" data-admin-action="reload">최신 현황 새로고침</button>' +
                    '</div>';
            }
            speakText(msg);

            if (res.ok && res.reload) {
                setTimeout(() => { location.reload(); }, 2200);
            } else if (btnEl) {
                btnEl.disabled = false;
                btnEl.innerHTML = origHtml;
            }
        })
        .catch(() => {
            alert('명령 실행 중 오류가 발생했습니다.');
            if (btnEl) {
                btnEl.disabled = false;
                btnEl.innerHTML = origHtml;
            }
        });
}

function requestAiCsDraft(btn) {
    const qid = btn.getAttribute('data-qid');
    const cat = btn.getAttribute('data-cat') || '';
    const title = btn.getAttribute('data-title') || '';
    const content = btn.getAttribute('data-content') || '';
    const area = document.getElementById('qna-ans-' + qid);

    btn.disabled = true;
    const orig = btn.innerHTML;
    btn.innerHTML = '<i class="fa-solid fa-spinner fa-spin"></i> 작성 중...';

    const params = new URLSearchParams({ mode: 'aiCsDraft', category: cat, title: title, content: content });
    fetch('Admin.wa?' + params.toString())
        .then(res => res.json())
        .then(data => {
            if (area && data.draft) area.value = data.draft;
        })
        .finally(() => {
            btn.disabled = false;
            btn.innerHTML = orig;
        });
}

function openRejectModal(btn) {
    document.getElementById('rejectCmd').value = btn.getAttribute('data-cmd') || 'PROJECT_STATUS';
    document.getElementById('rejectProductId').value = btn.getAttribute('data-pid');
    document.getElementById('rejectModalSub').value = btn.getAttribute('data-sub') || 'proj-1';
    document.getElementById('rejectModalTitle').textContent = '대상 프로젝트: ' + btn.getAttribute('data-title');
    const draft = btn.getAttribute('data-draft') || '프로젝트 세부 소개 및 리워드 구성 보완 후 재심사를 요청드립니다.';
    document.getElementById('rejectReasonInput').value = draft;
    document.getElementById('rejectModal').classList.add('open');
}

let currentReviewReqKey = 'NEW';

function openReviewFormModal(btn) {
    currentReviewReqKey = btn.getAttribute('data-reqkey') || 'NEW';
    const pid = btn.getAttribute('data-pid');
    const reqLabel = btn.getAttribute('data-reqlabel') || '등록요청';
    const stateLabel = btn.getAttribute('data-statelabel') || '';

    document.getElementById('rfProductId').value = pid;
    document.getElementById('rfPidText').textContent = '프로젝트 #' + pid;
    document.getElementById('rfReqBadge').textContent = reqLabel;
    document.getElementById('rfStateBadge').textContent = stateLabel;

    document.getElementById('rfTitle').textContent = btn.getAttribute('data-title') || '-';
    document.getElementById('rfMakerCat').textContent = (btn.getAttribute('data-maker') || '-') + ' · ' + (btn.getAttribute('data-category') || '-');
    document.getElementById('rfMoney').textContent = '목표 ' + (btn.getAttribute('data-target') || '-') + ' / 현재 ' + (btn.getAttribute('data-total') || '-') + ' (' + (btn.getAttribute('data-remday') || '-') + ')';
    document.getElementById('rfCore').textContent = btn.getAttribute('data-core') || '-';
    document.getElementById('rfReason').textContent = btn.getAttribute('data-reason') || '-';

    const draft = btn.getAttribute('data-draft') || '';
    const appBtn = document.getElementById('rfApproveBtn');
    const rejBtn = document.getElementById('rfRejectBtn');
    const reasonLabel = document.getElementById('rfReasonLabel');

    appBtn.style.background = '';
    appBtn.style.color = '';
    appBtn.className = 'adm-btn';

    if (currentReviewReqKey === 'EDIT') {
        reasonLabel.textContent = '수정 요청 사유';
        appBtn.textContent = '수정승인';
        appBtn.style.background = '#74c0fc';
        appBtn.style.color = '#fff';
        rejBtn.textContent = '수정반려';
        document.getElementById('rfRejectReason').value = draft || '수정 요청 내용 보완 후 재신청해 주세요.';
    } else if (currentReviewReqKey === 'CANCEL') {
        reasonLabel.textContent = '취소 신청 사유';
        appBtn.textContent = '취소승인';
        appBtn.classList.add('adm-btn-red');
        rejBtn.textContent = '취소반려';
        document.getElementById('rfRejectReason').value = '진행 중인 서포터 보호를 위해 취소 신청이 반려되었습니다.';
    } else {
        reasonLabel.textContent = '심사 메모/이력';
        appBtn.textContent = '등록승인';
        appBtn.classList.add('adm-btn-green');
        rejBtn.textContent = '등록반려';
        document.getElementById('rfRejectReason').value = draft || '프로젝트 세부 소개 및 리워드 구성 보완 후 재심사를 요청드립니다.';
    }

    document.getElementById('reviewFormModal').classList.add('open');
}

function submitReviewDecision(type) {
    const form = document.getElementById('reviewDecisionForm');
    const cmdEl = document.getElementById('rfCmd');
    const actEl = document.getElementById('rfAction');
    const reasonEl = document.getElementById('rfRejectReason');

    if (type === 'APPROVE') {
        if (currentReviewReqKey === 'EDIT') {
            if (!confirm('수정 권한을 승인할까요?\n기존 결제/예약 건은 자동 환불되며 구매자와 판매자에게 알림이 발송됩니다.')) return;
            cmdEl.value = 'EDIT_APPROVE';
            actEl.value = '';
        } else if (currentReviewReqKey === 'CANCEL') {
            if (!confirm('취소 신청을 승인할까요?\n기존 결제/예약 건이 전액 자동 환불되며 구매자와 판매자에게 알림이 발송됩니다.')) return;
            cmdEl.value = 'CANCEL_APPROVE';
            actEl.value = '';
        } else {
            cmdEl.value = 'PROJECT_STATUS';
            actEl.value = 'APPROVED';
        }
    } else {
        if (!reasonEl.value.trim()) {
            alert('반려 사유를 입력해 주세요.');
            reasonEl.focus();
            return;
        }
        if (currentReviewReqKey === 'EDIT') {
            cmdEl.value = 'EDIT_REJECT';
            actEl.value = '';
        } else if (currentReviewReqKey === 'CANCEL') {
            cmdEl.value = 'CANCEL_REJECT';
            actEl.value = '';
        } else {
            cmdEl.value = 'PROJECT_STATUS';
            actEl.value = 'REJECTED';
        }
    }
    form.submit();
}

function toggleProjHistory(pid, btn) {
    const rows = document.querySelectorAll('.proj-hist-row-' + pid);
    if (!rows.length) return;
    const isHidden = (rows[0].style.display === 'none');
    rows.forEach(tr => {
        tr.style.display = isHidden ? '' : 'none';
    });
    if (btn) {
        btn.textContent = btn.textContent.replace(isHidden ? '▾' : '▴', isHidden ? '▴' : '▾');
    }
}

function openStatementModal(btn) {
    document.getElementById('stTotalLabel').textContent = btn.dataset.fallback === 'true' ? '기존 모금액 (참고)' : '결제 완료 금액';
    document.getElementById('stTitle').textContent = '[#' + btn.getAttribute('data-id') + '] ' + btn.getAttribute('data-title');
    document.getElementById('stMaker').textContent = btn.getAttribute('data-maker');
    document.getElementById('stTotal').textContent = btn.getAttribute('data-total') + '원';
    document.getElementById('stFee').textContent = '- ' + btn.getAttribute('data-fee') + '원';
    document.getElementById('stPayout').textContent = btn.getAttribute('data-payout') + '원';
    document.getElementById('stMeta').textContent = btn.getAttribute('data-status') + ' (' + btn.getAttribute('data-date') + ')';
    document.getElementById('statementModal').classList.add('open');
}

function closeModal(id) {
    document.getElementById(id).classList.remove('open');
}

// Delegation also supports the refresh button created dynamically in the AI result.
document.addEventListener('click', event => {
    const target = event.target.closest?.('[data-admin-action]');
    if (!target) return;
    const data = target.dataset;
    switch (data.adminAction) {
        case 'tab': switchTab(data.adminTab, data.adminSub); break;
        case 'sub': switchSub(data.adminTab, data.adminSub); break;
        case 'briefing': readDailyBriefing(); break;
        case 'ai-command': executeAiCommand(data.adminCommand, data.adminDanger === 'true', target); break;
        case 'notice-dismiss': target.parentElement.style.display = 'none'; break;
        case 'project-filter': applyProjFilters(); break;
        case 'project-reset': resetProjFilters(); break;
        case 'bulk-review': runBulkReview(data.adminDecision); break;
        case 'check-all': toggleAllProjCheck(target); break;
        case 'history': toggleProjHistory(Number(data.adminProjectId), target); break;
        case 'review-open': openReviewFormModal(target); break;
        case 'cs-draft': requestAiCsDraft(target); break;
        case 'reload': window.location.reload(); break;
        case 'finance-filter': AdminDashboardCharts.openFinance(data.adminFinanceFilter); break;
        case 'modal-close': closeModal(data.adminModal); break;
        case 'review-decision': submitReviewDecision(data.adminDecision); break;
        case 'print': window.print(); break;
    }
});
document.addEventListener('keydown', event => {
    if (event.target.dataset?.adminEnter === 'project-filter' && event.key === 'Enter') applyProjFilters();
});
document.addEventListener('input', event => {
    const table = event.target.dataset?.adminTable;
    if (table) filterTable(table, event.target.value);
});
document.addEventListener('change', event => {
    if (event.target.dataset?.adminChange === 'selection') updateBulkSelectionCount();
});
document.addEventListener('submit', event => {
    const message = event.target.dataset?.adminConfirm;
    if (message !== undefined && !confirm(message)) event.preventDefault();
});

document.addEventListener('click', function (e) {
    const runBtn = e.target.closest('[data-search-run]');
    if (runBtn) {
        const input = document.getElementById(runBtn.dataset.searchRun);
        const table = document.getElementById(runBtn.dataset.searchTable);
        if (!input || !table) return;
        const kw = input.value.trim().toLowerCase();
        table.querySelectorAll('tbody tr').forEach(function (tr) {
            const matched = !kw || tr.textContent.toLowerCase().includes(kw);
            tr.style.display = matched ? '' : 'none';
            tr.hidden = !matched;
        });
        return;
    }

    const resetBtn = e.target.closest('[data-search-reset]');
    if (resetBtn) {
        const input = document.getElementById(resetBtn.dataset.searchReset);
        const table = document.getElementById(resetBtn.dataset.searchTable);
        if (input) {
            input.value = '';
            input.dispatchEvent(new Event('input', { bubbles: true }));
        }
        if (table) {
            table.querySelectorAll('tbody tr').forEach(function (tr) {
                tr.style.display = '';
                tr.hidden = false;
            });
        }
    }
});
document.addEventListener('click', function (e) {
    const openBtn = e.target.closest('[data-fds-modal-open]');
    if (openBtn) {
        const modal = document.getElementById('fdsActionModal');
        if (!modal) return;

        const targetStatus = openBtn.dataset.fdsModalOpen; // REFUNDED or SUCCESS
        const isCancel = targetStatus === 'REFUNDED';

        document.getElementById('fdsOrderIdText').textContent = '주문 #' + openBtn.dataset.orderId;
        document.getElementById('fdsModalProject').textContent = openBtn.dataset.project || '';
        document.getElementById('fdsModalSupporter').textContent = openBtn.dataset.supporter || '';
        document.getElementById('fdsModalAmount').textContent = openBtn.dataset.amount || '';
        document.getElementById('fdsModalDate').textContent = openBtn.dataset.date || '';

        const actionBadge = document.getElementById('fdsActionBadge');
        actionBadge.textContent = isCancel ? '결제 예약 취소' : '결제 예약 승인';
        actionBadge.className = 'adm-pill ' + (isCancel ? 'pill-bad' : 'pill-ok');

        const stateBadge = document.getElementById('fdsStateBadge');
        stateBadge.textContent = openBtn.dataset.state || '';
        stateBadge.className = 'adm-pill ' + (openBtn.dataset.state === '예약 취소됨' ? 'pill-bad' : 'pill-ok');

        document.getElementById('fdsFormOrderId').value = openBtn.dataset.orderId || '';
        document.getElementById('fdsFormPayStatus').value = targetStatus;

        const reasonInput = document.getElementById('fdsReasonInput');
        reasonInput.value = '';
        reasonInput.placeholder = isCancel
            ? '결제 예약을 취소하는 사유를 입력하세요. (예: 고액 이상 거래 의심)'
            : '결제 예약을 승인(복구)하는 사유를 입력하세요. (예: 본인 확인 완료)';

        const submitBtn = document.getElementById('fdsSubmitBtn');
        submitBtn.textContent = isCancel ? '결제 예약 취소 확정' : '결제 예약 승인 확정';
        submitBtn.className = 'adm-btn ' + (isCancel ? 'adm-btn-red' : 'adm-btn-green');

        modal.classList.add('open', 'show', 'active');
        modal.style.display = 'flex';
        setTimeout(function () { reasonInput.focus(); }, 50);
        return;
    }

    const closeBtn = e.target.closest('[data-fds-modal-close]');
    const modal = document.getElementById('fdsActionModal');
    if (closeBtn || (modal && e.target === modal)) {
        if (modal) {
            modal.classList.remove('open', 'show', 'active');
            modal.style.display = 'none';
        }
    }
});

document.addEventListener('submit', function (e) {
    if (e.target && e.target.id === 'fdsActionForm') {
        const modal = document.getElementById('fdsActionModal');
        if (modal) {
            modal.classList.remove('open', 'show', 'active');
            modal.style.display = 'none';
        }
    }
});

document.addEventListener('click', function (e) {
    // 1:1 문의 / 신고 모달 열기
    const csBtn = e.target.closest('[data-cs-modal-open]');
    if (csBtn) {
        const modal = document.getElementById('csAnswerModal');
        if (!modal) return;

        const isReport = csBtn.dataset.csModalOpen === 'REPORT';
        const isWaiting = csBtn.dataset.status === '답변 대기';

        document.getElementById('csModalTypeTitle').textContent = isReport ? '🚨 신고 접수 상세' : '💬 1:1 문의 상세';

        const catBadge = document.getElementById('csModalCatBadge');
        catBadge.textContent = csBtn.dataset.cat || '';
        catBadge.className = 'adm-pill ' + (isReport ? 'pill-bad' : 'pill-gray');

        const stateBadge = document.getElementById('csModalStateBadge');
        stateBadge.textContent = csBtn.dataset.status || '';
        stateBadge.className = 'adm-pill ' + (isWaiting ? 'pill-warn' : 'pill-ok');

        document.getElementById('csModalTitle').textContent = csBtn.dataset.title || '';
        document.getElementById('csModalMeta').textContent = (csBtn.dataset.writer || '') + ' · ' + (csBtn.dataset.date || '');
        document.getElementById('csModalContent').textContent = csBtn.dataset.content || '';

        document.getElementById('csFormCmd').value = isReport ? 'REPORT_ANSWER' : 'QNA_ANSWER';
        document.getElementById('csFormSub').value = isReport ? 'cs-4' : 'cs-1';

        const targetIdInput = document.getElementById('csFormTargetId');
        targetIdInput.name = isReport ? 'reportId' : 'qnaId';
        targetIdInput.value = csBtn.dataset.id || '';

        const textarea = modal.querySelector('textarea[name="answer"]');
        textarea.id = 'qna-ans-' + (csBtn.dataset.qid || 'modal');
        textarea.value = csBtn.dataset.answer || '';

        const aiBtn = document.getElementById('csModalAiBtn');
        aiBtn.dataset.qid = csBtn.dataset.qid || 'modal';
        aiBtn.dataset.cat = csBtn.dataset.cat || '';
        aiBtn.dataset.title = csBtn.dataset.title || '';
        aiBtn.dataset.content = csBtn.dataset.content || '';

        modal.classList.add('open', 'show', 'active');
        modal.style.display = 'flex';
        return;
    }

    const csModal = document.getElementById('csAnswerModal');
    if (e.target.closest('[data-cs-modal-close]') || (csModal && e.target === csModal)) {
        if (csModal) {
            csModal.classList.remove('open', 'show', 'active');
            csModal.style.display = 'none';
        }
        return;
    }

    // 리뷰 상세/삭제 모달 열기
    const rvBtn = e.target.closest('[data-review-modal-open]');
    if (rvBtn) {
        const modal = document.getElementById('csReviewModal');
        if (!modal) return;

        const star = parseInt(rvBtn.dataset.star || '5', 10);
        const starBadge = document.getElementById('rvModalStarBadge');
        starBadge.textContent = '★ ' + star + '점';
        starBadge.className = 'adm-pill ' + (star <= 2 ? 'pill-bad' : 'pill-ok');

        document.getElementById('rvModalProject').textContent = rvBtn.dataset.project || '';
        document.getElementById('rvModalMeta').textContent = (rvBtn.dataset.writer || '') + ' · ' + (rvBtn.dataset.date || '');
        document.getElementById('rvModalContent').textContent = rvBtn.dataset.content || '';
        document.getElementById('rvFormCommentId').value = rvBtn.dataset.commentId || '';

        modal.classList.add('open', 'show', 'active');
        modal.style.display = 'flex';
        return;
    }

    const rvModal = document.getElementById('csReviewModal');
    if (e.target.closest('[data-review-modal-close]') || (rvModal && e.target === rvModal)) {
        if (rvModal) {
            rvModal.classList.remove('open', 'show', 'active');
            rvModal.style.display = 'none';
        }
    }
});

(function () {
    function applyNoticeFilterAndSort() {
        const table = document.getElementById('tbl-cs-3');
        if (!table) return;
        const tbody = table.querySelector('tbody');
        if (!tbody) return;

        const typeVal = (document.getElementById('cs-notice-type')?.value || '').toUpperCase();
        const sortVal = document.getElementById('cs-notice-sort')?.value || 'DESC';
        const kw = (document.getElementById('cs-notice-search')?.value || '').trim().toLowerCase();

        const rows = Array.from(tbody.querySelectorAll('tr:not([data-empty-row])'));
        if (rows.length === 0) return;

        rows.sort(function (a, b) {
            const da = a.dataset.noticeDate || '';
            const db = b.dataset.noticeDate || '';
            let cmp = da.localeCompare(db);
            if (cmp === 0) {
                cmp = (parseInt(a.dataset.noticeId || '0', 10) || 0) - (parseInt(b.dataset.noticeId || '0', 10) || 0);
            }
            return sortVal === 'ASC' ? cmp : -cmp;
        });

        let visibleCount = 0;
        rows.forEach(function (tr) {
            tbody.appendChild(tr);
            const rowType = (tr.dataset.noticeType || '').toUpperCase();
            const matchType = !typeVal || rowType === typeVal;
            const matchKw = !kw || tr.textContent.toLowerCase().includes(kw);
            const show = matchType && matchKw;
            tr.style.display = show ? '' : 'none';
            tr.hidden = !show;
            if (show) visibleCount++;
        });

        const countEl = document.getElementById('cs-notice-count');
        if (countEl) countEl.textContent = String(visibleCount);
    }

    document.addEventListener('change', function (e) {
        if (e.target && (e.target.id === 'cs-notice-type' || e.target.id === 'cs-notice-sort')) {
            applyNoticeFilterAndSort();
        }
    });

    document.addEventListener('keydown', function (e) {
        if (e.target && e.target.id === 'cs-notice-search' && e.key === 'Enter') {
            e.preventDefault();
            applyNoticeFilterAndSort();
        }
    });

    document.addEventListener('click', function (e) {
        if (e.target.closest('#cs-notice-run')) {
            applyNoticeFilterAndSort();
            return;
        }
        if (e.target.closest('#cs-notice-reset')) {
            const typeEl = document.getElementById('cs-notice-type');
            const sortEl = document.getElementById('cs-notice-sort');
            const searchEl = document.getElementById('cs-notice-search');
            if (typeEl) typeEl.value = '';
            if (sortEl) sortEl.value = 'DESC';
            if (searchEl) searchEl.value = '';
            applyNoticeFilterAndSort();
        }
    });
})();

(function () {
    async function runDashAiSearch() {
        const input = document.getElementById('dashAiSearchInput');
        const answerWrap = document.getElementById('dashAiAnswerWrap');
        const answerTitle = document.getElementById('dashAiAnswerTitle');
        const answerBody = document.getElementById('dashAiAnswerBody');
        const briefWrap = document.getElementById('dashBriefingWrap');
        const resetBtn = document.getElementById('dashAiResetBtn');
        if (!input || !answerWrap || !briefWrap) return;

        const q = input.value.trim();
        if (resetBtn) resetBtn.style.display = 'inline-flex';

        // 검색어가 비어 있으면 오늘의 운영 브리핑 요약 표시
        if (!q) {
            answerWrap.style.display = 'none';
            briefWrap.style.display = 'block';
            return;
        }

        // 검색어가 있으면 서버 AI 비서(mode=aiAsk) 호출
        briefWrap.style.display = 'none';
        answerWrap.style.display = 'block';
        if (answerTitle) answerTitle.textContent = '🤖 AI 분석 중...';
        if (answerBody) answerBody.textContent = '데이터를 조회하고 답변을 생성하고 있습니다.';

        try {
            const res = await fetch('Admin.wa?mode=aiAsk&q=' + encodeURIComponent(q), {
                headers: { 'Accept': 'application/json' }
            });
            const data = await res.json();
            const reply = data.answer || data.reply || data.message || data.text || '응답을 불러오지 못했습니다.';
            if (answerTitle) answerTitle.textContent = '🤖 AI 검색 응답 ("' + q + '")';
            if (answerBody) answerBody.textContent = reply;
        } catch (err) {
            if (answerTitle) answerTitle.textContent = '📋 AI 연결 지연 — 오늘의 운영 브리핑 표시';
            answerWrap.style.display = 'none';
            briefWrap.style.display = 'block';
        }
    }

    document.addEventListener('click', function (e) {
        if (e.target.closest('#dashAiSearchBtn')) {
            runDashAiSearch();
            return;
        }
        if (e.target.closest('#dashAiResetBtn')) {
            const input = document.getElementById('dashAiSearchInput');
            const answerWrap = document.getElementById('dashAiAnswerWrap');
            const briefWrap = document.getElementById('dashBriefingWrap');
            const resetBtn = document.getElementById('dashAiResetBtn');
            if (input) input.value = '';
            if (answerWrap) answerWrap.style.display = 'none';
            if (briefWrap) briefWrap.style.display = 'none';
            if (resetBtn) resetBtn.style.display = 'none';
        }
    });

    document.addEventListener('keydown', function (e) {
        if (e.target && e.target.id === 'dashAiSearchInput' && e.key === 'Enter') {
            e.preventDefault();
            runDashAiSearch();
        }
    });
})();

document.addEventListener('click', function (e) {
    const perfBtn = e.target.closest('[data-perf-tab]');
    if (!perfBtn) return;

    const target = perfBtn.dataset.perfTab;
    const periodPanel = document.getElementById('perf-panel-period');
    const categoryPanel = document.getElementById('perf-panel-category');
    if (!periodPanel || !categoryPanel) return;

    periodPanel.style.display = target === 'period' ? '' : 'none';
    categoryPanel.style.display = target === 'category' ? '' : 'none';
	
	if (window.AdminDashboardCharts){
		window.AdminDashboardCharts.render(target == 'period' ? periodPanel : categoryPanel);
	}

    document.querySelectorAll('[data-perf-tab]').forEach(function (btn) {
        const isActive = btn.dataset.perfTab === target;
        btn.classList.toggle('adm-btn-dark', isActive);
        btn.classList.toggle('adm-btn-outline', !isActive);
    });
});

/* ==========================================================================
   이상 거래(FDS) 목록 정렬 (최신순 / 오래된순 / 고액결제순)
   ========================================================================== */
function sortFdsTable() {
    var sortSelect = document.getElementById('fds-sort');
    var table = document.getElementById('tbl-fin-4');
    if (!sortSelect || !table || !table.tBodies.length) return;

    var tbody = table.tBodies[0];
    var rows = Array.prototype.slice.call(tbody.querySelectorAll('tr[data-fds-order-id]'));
    if (rows.length <= 1) return;

    var mode = sortSelect.value;
    rows.sort(function(a, b) {
        var dateA = a.getAttribute('data-fds-date') || '';
        var dateB = b.getAttribute('data-fds-date') || '';
        var idA = parseInt(a.getAttribute('data-fds-order-id'), 10) || 0;
        var idB = parseInt(b.getAttribute('data-fds-order-id'), 10) || 0;
        var amtA = parseInt(a.getAttribute('data-fds-amount'), 10) || 0;
        var amtB = parseInt(b.getAttribute('data-fds-amount'), 10) || 0;

        if (mode === 'DATE_ASC') {
            var ascCmp = dateA.localeCompare(dateB);
            return ascCmp !== 0 ? ascCmp : (idA - idB);
        }
        if (mode === 'AMOUNT_DESC') {
            if (amtB !== amtA) return amtB - amtA;
            var amtDateCmp = dateB.localeCompare(dateA);
            return amtDateCmp !== 0 ? amtDateCmp : (idB - idA);
        }
        // 기본값: DATE_DESC (최신순)
        var descCmp = dateB.localeCompare(dateA);
        return descCmp !== 0 ? descCmp : (idB - idA);
    });

    for (var i = 0; i < rows.length; i++) {
        tbody.appendChild(rows[i]);
    }
}

document.addEventListener('DOMContentLoaded', function() {
    var sortSelect = document.getElementById('fds-sort');
    if (!sortSelect) return;

    sortSelect.addEventListener('change', sortFdsTable);

    var runBtn = document.querySelector('[data-search-run="fds-search"]');
    if (runBtn) {
        runBtn.addEventListener('click', sortFdsTable);
    }

    var resetBtn = document.querySelector('[data-search-reset="fds-search"]');
    if (resetBtn) {
        resetBtn.addEventListener('click', function() {
            sortSelect.value = 'DATE_DESC';
            sortFdsTable();
        });
    }

    sortFdsTable();
});

(function () {
    function isAppMode() {
        return getComputedStyle(document.documentElement)
            .getPropertyValue('--is-app-mode').trim() === '1';
    }

    function checkAdminViewport() {
        var overlay = document.getElementById('adminPcOnlyOverlay');
        if (!overlay) return;

        if (isAppMode()) {
            overlay.classList.add('is-blocked');
            overlay.style.display = 'flex';
            document.body.style.overflow = 'hidden';
        } else {
            overlay.classList.remove('is-blocked');
            overlay.style.display = 'none';
            document.body.style.overflow = '';
        }
    }

    window.addEventListener('DOMContentLoaded', checkAdminViewport);
    window.addEventListener('resize', checkAdminViewport);
    checkAdminViewport();
})();
   
   /* ==========================================================================
      게시판 관리 (1:1 문의 / 리뷰 / 신고) 상태·별점 필터 + 최신순/오래된순 정렬 + 검색
      ========================================================================== */
   (function () {
       var CS_CONFIGS = [
           {
               tableId: 'tbl-cs-1',
               filterId: 'cs-qna-status',
               sortId: 'cs-qna-sort',
               searchId: 'cs-qna-search',
               runId: 'cs-qna-run',
               resetId: 'cs-qna-reset',
               countId: 'cs-qna-count'
           },
           {
               tableId: 'tbl-cs-2',
               filterId: 'cs-review-grade',
               sortId: 'cs-review-sort',
               searchId: 'cs-review-search',
               runId: 'cs-review-run',
               resetId: 'cs-review-reset',
               countId: 'cs-review-count'
           },
           {
               tableId: 'tbl-cs-4',
               filterId: 'cs-report-status',
               sortId: 'cs-report-sort',
               searchId: 'cs-report-search',
               runId: 'cs-report-run',
               resetId: 'cs-report-reset',
               countId: 'cs-report-count'
           }
       ];

       function applyCsFilterAndSort(cfg) {
           var table = document.getElementById(cfg.tableId);
           if (!table) return;
           var tbody = table.querySelector('tbody');
           if (!tbody) return;

           var filterVal = (document.getElementById(cfg.filterId)?.value || '').toUpperCase();
           var sortVal = document.getElementById(cfg.sortId)?.value || 'DESC';
           var kw = (document.getElementById(cfg.searchId)?.value || '').trim().toLowerCase();

           var rows = Array.from(tbody.querySelectorAll('tr:not([data-empty-row])'));
           if (rows.length === 0) return;

           rows.sort(function (a, b) {
               var da = a.dataset.csDate || '';
               var db = b.dataset.csDate || '';
               var cmp = da.localeCompare(db);
               if (cmp === 0) {
                   cmp = (parseInt(a.dataset.csId || '0', 10) || 0) - (parseInt(b.dataset.csId || '0', 10) || 0);
               }
               return sortVal === 'ASC' ? cmp : -cmp;
           });

           var visibleCount = 0;
           rows.forEach(function (tr) {
               tbody.appendChild(tr);
               var rowFilter = (tr.dataset.csFilter || '').toUpperCase();
               var matchFilter = !filterVal || rowFilter === filterVal;
               var matchKw = !kw || tr.textContent.toLowerCase().includes(kw);
               var show = matchFilter && matchKw;
               tr.style.display = show ? '' : 'none';
               tr.hidden = !show;
               if (show) visibleCount++;
           });

           var countEl = document.getElementById(cfg.countId);
           if (countEl) countEl.textContent = String(visibleCount);
       }

       CS_CONFIGS.forEach(function (cfg) {
           document.addEventListener('change', function (e) {
               if (e.target && (e.target.id === cfg.filterId || e.target.id === cfg.sortId)) {
                   applyCsFilterAndSort(cfg);
               }
           });

           document.addEventListener('input', function (e) {
               if (e.target && e.target.id === cfg.searchId) {
                   applyCsFilterAndSort(cfg);
               }
           });

           document.addEventListener('keydown', function (e) {
               if (e.target && e.target.id === cfg.searchId && e.key === 'Enter') {
                   e.preventDefault();
                   applyCsFilterAndSort(cfg);
               }
           });

           document.addEventListener('click', function (e) {
               if (e.target.closest('#' + cfg.runId)) {
                   applyCsFilterAndSort(cfg);
                   return;
               }
               if (e.target.closest('#' + cfg.resetId)) {
                   var filterEl = document.getElementById(cfg.filterId);
                   var sortEl = document.getElementById(cfg.sortId);
                   var searchEl = document.getElementById(cfg.searchId);
                   if (filterEl) filterEl.value = '';
                   if (sortEl) sortEl.value = 'DESC';
                   if (searchEl) searchEl.value = '';
                   applyCsFilterAndSort(cfg);
               }
           });
       });

       window.addEventListener('DOMContentLoaded', function () {
           CS_CONFIGS.forEach(applyCsFilterAndSort);
       });
   })();  