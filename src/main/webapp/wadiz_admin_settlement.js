(function () {
    'use strict';
    const $ = id => document.getElementById(id);
    const form = $('settlement-form');
    if (!form) return;
    const body = $('settlement-rows');
    const count = $('settlement-count');
    const pages = $('settlement-pages');
    const scope = form.elements.namedItem('scope');
    const stage = form.elements.namedItem('stage');
    const status = form.elements.namedItem('status');
    const batchForm = $('settlement-batch-form');
    const selectAll = $('settlement-select-all');
    const batchApprove = $('settlement-batch-approve');
    const clearSelection = $('settlement-clear-selection');
    const number = value => new Intl.NumberFormat('ko-KR').format(value ?? 0);
    const label = value => value == null || value === '' ? '—' : String(value);
    const stages = { RECRUITING: '모집 중', CLOSING: '마감 처리 중', SUCCESS: '달성 종료', FAILED: '미달성 종료', OTHER: '기타' };
    const statuses = { READY: '정산 대기', SETTLED: '정산 완료', REFUNDED: '일괄 환불' };
    let controller = null;
    let applied = null;

    function eligibleChecks() {
        return Array.from(body.querySelectorAll('.settlement-select:not(:disabled)'));
    }
    function syncSelection() {
        const checks = eligibleChecks();
        const selected = checks.filter(check => check.checked);
        selectAll.disabled = checks.length === 0;
        selectAll.checked = checks.length > 0 && selected.length === checks.length;
        selectAll.indeterminate = selected.length > 0 && selected.length < checks.length;
        $('settlement-selected-count').textContent = '선택 ' + number(selected.length) + '건';
        batchApprove.disabled = selected.length === 0;
        clearSelection.disabled = selected.length === 0;
    }

    function element(tag, value, className) {
        const el = document.createElement(tag);
        if (value != null) el.textContent = value;
        if (className) el.className = className;
        return el;
    }
    function cell(row, value, className) {
        const td = element('td', value, className);
        row.append(td);
        return td;
    }
    function button(title, handler, style) {
        const b = element('button', title, 'adm-btn adm-btn-sm ' + (style || 'adm-btn-outline'));
        b.type = 'button';
        b.addEventListener('click', handler);
        return b;
    }
    function showMessage(message, retry) {
        const row = element('tr');
        const td = cell(row, message, 'purchase-empty');
        td.colSpan = 9;
        if (retry) td.append(document.createElement('br'), button('다시 조회', retry));
        body.replaceChildren(row);
        syncSelection();
    }
    function approvalForm(project) {
        const submit = document.createElement('form');
        submit.action = 'AdminStatusAction.wa';
        submit.method = 'post';
        submit.style.display = 'inline';
        const fields = { cmd: 'SETTLE_APPROVE', tab: 'finance', sub: 'fin-1', productId: project.productId,
            csrf: batchForm.elements.namedItem('csrf').value };
        Object.entries(fields).forEach(([name, value]) => {
            const input = document.createElement('input');
            input.type = 'hidden';
            input.name = name;
            input.value = value;
            submit.append(input);
        });
        const approve = element('button', '정산 승인', 'adm-btn adm-btn-sm adm-btn-green');
        approve.type = 'submit';
        submit.append(approve);
        submit.addEventListener('submit', event => {
            if (!window.confirm('이 프로젝트의 정산 승인을 진행할까요?')) event.preventDefault();
        });
        return submit;
    }
    function statementButton(project) {
        const b = button('📄 명세서', () => window.openStatementModal(b));
        Object.assign(b.dataset, {
            id: project.productId, title: label(project.title), maker: label(project.maker),
            total: number(project.fundedAmount), fee: number(project.fee), payout: number(project.payout),
            status: statuses[project.status] || label(project.status), date: project.settledAt || '-',
            fallback: String(project.usesFallback)
        });
        return b;
    }
    function renderRow(project) {
        const row = element('tr');
        const check = document.createElement('input');
        check.type = 'checkbox';
        check.className = 'settlement-select';
        check.name = 'productId';
        check.value = project.productId;
        check.setAttribute('form', batchForm.id);
        check.setAttribute('aria-label', '#' + project.productId + ' ' + label(project.title) + ' 선택');
        check.disabled = !project.eligible;
        check.addEventListener('change', syncSelection);
        cell(row, null, 'settlement-select-cell').append(check);
        cell(row, '#' + project.productId);
        const title = cell(row);
        title.append(element('div', label(project.title), 'purchase-primary'),
            element('div', label(project.maker) + ' · ' + (stages[project.stage] || '기타'), 'purchase-secondary'));
        cell(row, number(project.achievement) + '%', 'purchase-number');
        const funded = cell(row, number(project.fundedAmount) + '원', 'purchase-number');
        if (project.usesFallback) funded.append(element('div', '기존 모금액(참고)', 'purchase-secondary'));
        cell(row, number(project.fee) + '원', 'purchase-number settlement-fee');
        cell(row, number(project.payout) + '원', 'purchase-number settlement-payout');
        const state = cell(row);
        const tone = project.status === 'SETTLED' ? 'pill-ok' : project.status === 'REFUNDED' ? 'pill-bad' : 'pill-warn';
        state.append(element('span', statuses[project.status] || label(project.status), 'adm-pill ' + tone));
        if (project.settledAt) state.append(element('div', project.settledAt, 'purchase-secondary'));
        if (project.status === 'READY' && !project.eligible) {
            const reasons = [];
            if (project.stage !== 'SUCCESS') reasons.push('달성 종료 전');
            if (!project.paidCount) reasons.push('결제 완료 없음');
            if (project.unresolvedCount) reasons.push('미확정 결제 ' + number(project.unresolvedCount) + '건');
            state.append(element('div', reasons.join(' · ') || '정산 조건 미충족', 'purchase-secondary'));
        }
        const actions = cell(row, null, 'settlement-actions');
        if (project.eligible) actions.append(approvalForm(project), document.createTextNode(' '));
        else if (project.status === 'READY') {
            const unavailable = element('button', '정산 승인', 'adm-btn adm-btn-sm adm-btn-outline');
            unavailable.type = 'button';
            unavailable.disabled = true;
            unavailable.title = '정산 조건 미충족';
            actions.append(unavailable, document.createTextNode(' '));
        }
        actions.append(statementButton(project));
        body.append(row);
    }
    function renderPages(result) {
        const prev = button('이전', () => load(result.page - 1));
        const next = button('다음', () => load(result.page + 1));
        prev.disabled = result.page <= 1;
        next.disabled = result.page >= result.pages;
        pages.replaceChildren(prev, element('span', number(result.page) + ' / ' + number(result.pages)), next);
    }
    async function load(page) {
        if (controller) controller.abort();
        const request = new AbortController();
        controller = request;
        const params = new URLSearchParams(applied);
        params.set('mode', 'settlementProjects');
        params.set('page', page);
        count.textContent = '조회 중…';
        $('settlement-scope-note').textContent = params.get('scope') === 'eligible'
            ? '달성 종료 · 정산 대기 · 결제 완료 건 존재 · 미확정 결제 없음'
            : '전체 승인 프로젝트 · 정산 가능 조건을 충족한 경우에만 승인 버튼 표시 · 처리일은 한국 시간';
        pages.replaceChildren();
        showMessage('정산 목록을 불러오는 중입니다.');
        try {
            const response = await fetch('Admin.wa?' + params, {
                signal: request.signal, cache: 'no-store', credentials: 'same-origin'
            });
            if (!response.ok) {
                if (response.status === 401 || response.status === 403) throw new Error('관리자 로그인 후 다시 조회해 주세요.');
                throw new Error('정산 목록 조회에 실패했습니다.');
            }
            const result = await response.json();
            if (controller !== request || request.signal.aborted) return;
            count.textContent = '프로젝트 ' + number(result.count) + '건';
            body.replaceChildren();
            if (!result.rows.length) showMessage('조건에 맞는 정산 프로젝트가 없습니다.');
            else result.rows.forEach(renderRow);
            syncSelection();
            if (result.count > 0) renderPages(result);
        } catch (error) {
            if (controller !== request || request.signal.aborted) return;
            count.textContent = '조회 실패';
            showMessage(error.message || '조회 중 오류가 발생했습니다.', () => load(page));
        }
    }
    function submit() {
        applied = new URLSearchParams(new FormData(form));
        load(1);
    }
    function incompatibleWithEligible() {
        return (stage.value && stage.value !== 'SUCCESS') || (status.value && status.value !== 'READY');
    }
    form.addEventListener('submit', event => {
        event.preventDefault();
        submit();
    });
    form.querySelectorAll('select').forEach(select => select.addEventListener('change', () => {
        if (select === scope && scope.value === 'eligible') {
            if (stage.value !== 'SUCCESS') stage.value = '';
            if (status.value !== 'READY') status.value = '';
        } else if (scope.value === 'eligible' && incompatibleWithEligible()) {
            scope.value = 'all';
        }
        submit();
    }));
    $('settlement-reset').addEventListener('click', () => {
        form.reset();
        submit();
    });
    $('settlement-refresh').addEventListener('click', submit);
    selectAll.addEventListener('change', () => {
        eligibleChecks().forEach(check => { check.checked = selectAll.checked; });
        syncSelection();
    });
    clearSelection.addEventListener('click', () => {
        eligibleChecks().forEach(check => { check.checked = false; });
        syncSelection();
    });
    batchForm.addEventListener('submit', event => {
        const selected = eligibleChecks().filter(check => check.checked).length;
        if (!selected || !window.confirm('선택한 ' + number(selected) + '건의 정산 승인을 진행할까요?')) {
            event.preventDefault();
            return;
        }
        batchApprove.disabled = true;
    });
    window.AdminSettlementList = { activate: submit };
}());
