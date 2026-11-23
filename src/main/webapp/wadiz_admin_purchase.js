(function () {
    'use strict';
    const $ = id => document.getElementById(id);
    const projectForm = $('purchase-project-form');
    const orderForm = $('purchase-order-form');
    const dialog = $('purchase-dialog');
    if (!projectForm || !orderForm || !dialog) return;

    const number = value => new Intl.NumberFormat('ko-KR').format(value ?? 0);
    const money = value => number(value) + '원';
    const label = value => value == null || value === '' ? '—' : String(value);
    const state = {
        project: { form: projectForm, body: $('purchase-project-rows'), count: $('purchase-project-count'), pages: $('purchase-project-pages') },
        order: { form: orderForm, body: $('purchase-order-rows'), count: $('purchase-order-count'), pages: $('purchase-order-pages') }
    };
    let selected = null;
    const element = (tag, value, className) => {
        const el = document.createElement(tag);
        if (value != null) el.textContent = value;
        if (className) el.className = className;
        return el;
    };
    function cell(row, value, className) {
        const td = element('td', value, className);
        row.append(td);
        return td;
    }
    function stacked(row, primary, secondary) {
        const td = cell(row);
        td.append(element('div', label(primary), 'purchase-primary'), element('div', label(secondary), 'purchase-secondary'));
        return td;
    }
    function badge(row, value) {
        const good = ['결제 완료', '달성 종료', '모집 중'];
        const bad = ['환불 완료', '결제 실패', '미청구 종료', '미달성 종료', '예약 취소'];
        const warning = ['결제 예약', '청구 중', '확인 필요', '마감 처리 중'];
        const tone = good.includes(value) ? 'pill-ok' : bad.includes(value) ? 'pill-bad' : warning.includes(value) ? 'pill-warn' : 'pill-gray';
        const td = cell(row);
        td.append(element('span', label(value), 'adm-pill ' + tone));
        return td;
    }
    function button(title, handler) {
        const b = element('button', title, 'adm-btn adm-btn-sm adm-btn-outline');
        b.type = 'button';
        b.addEventListener('click', handler);
        return b;
    }
    function message(view, text, retry) {
        const row = element('tr');
        const td = cell(row, text, 'purchase-empty');
        td.colSpan = 6;
        if (retry) {
            td.append(document.createElement('br'), button('다시 조회', retry));
        }
        view.body.replaceChildren(row);
    }
    function projectRow(project, body) {
        const row = element('tr');
        stacked(row, project.title, '#' + project.productId + ' · ' + label(project.maker));
        badge(row, project.stage);
        const totalCell = cell(row, number(project.orderCount) + '건', 'purchase-number');
        const payment = state.project.params.get('payment');
        if (payment) {
            totalCell.append(element('div', payment + ' ' + number(project.matchedCount) + '건', 'purchase-secondary'));
        }
        cell(row, number(project.paidCount) + '건', 'purchase-number');
        cell(row, money(project.paidAmount), 'purchase-number');
        cell(row).append(button('구매이력 상세', () => openOrders(project)));
        body.append(row);
    }
    function orderRow(order, body) {
        const row = element('tr');
        stacked(row, '#' + order.orderId, order.orderedAt);
        stacked(row, order.customer, order.userId);
        stacked(row, order.reward, number(order.quantity) + '개');
        cell(row, money(order.amount), 'purchase-number');
        badge(row, order.payment).append(element('div',
            order.paidAt ? '결제일: ' + order.paidAt : '결제일: —', 'purchase-secondary'));
        const details = element('tr', null, 'purchase-details');
        details.hidden = true;
        details.id = 'purchase-detail-' + order.orderId;
        const td = cell(details);
        td.colSpan = 6;
        const list = element('dl');
        for (const [key, value] of [['결제 수단', order.method], ['수령인', order.receiver], ['연락처', order.phone], ['배송지', order.address]]) {
            list.append(element('dt', key), element('dd', label(value), key === '배송지' ? 'purchase-address' : ''));
        }
        td.append(list);
        const toggle = button('상세 보기', () => {
            details.hidden = !details.hidden;
            toggle.textContent = details.hidden ? '상세 보기' : '접기';
            toggle.setAttribute('aria-expanded', String(!details.hidden));
        });
        toggle.setAttribute('aria-expanded', 'false');
        toggle.setAttribute('aria-controls', details.id);
        cell(row).append(toggle);
        body.append(row, details);
    }
    function renderPages(kind, result) {
        const view = state[kind];
        const prev = button('이전', () => load(kind, result.page - 1));
        const next = button('다음', () => load(kind, result.page + 1));
        prev.disabled = result.page <= 1;
        next.disabled = result.page >= result.pages;
        view.pages.replaceChildren(prev, element('span', number(result.page) + ' / ' + number(result.pages)), next);
    }
    function snapshot(kind) {
        state[kind].params = new URLSearchParams(new FormData(state[kind].form));
    }
    function submit(kind) {
        if (kind === 'order') {
            const from = orderForm.elements.namedItem('from');
            const to = orderForm.elements.namedItem('to');
            to.setCustomValidity(from.value && to.value && from.value > to.value ? '종료일은 시작일 이후여야 합니다.' : '');
        }
        if (!state[kind].form.reportValidity()) return;
        snapshot(kind);
        load(kind, 1);
    }
    async function load(kind, page) {
        const view = state[kind];
        if (kind === 'order' && !selected) return;
        if (view.controller) view.controller.abort();
        const controller = new AbortController();
        view.controller = controller;
        const params = new URLSearchParams(view.params);
        params.set('mode', kind === 'project' ? 'purchaseProjects' : 'purchaseOrders');
        params.set('page', page);
        if (kind === 'order') params.set('productId', selected.productId);
        view.count.textContent = '조회 중…';
        view.pages.replaceChildren();
        message(view, '데이터를 불러오는 중입니다.');
        try {
            const response = await fetch('Admin.wa?' + params, {
                signal: controller.signal, cache: 'no-store', credentials: 'same-origin'
            });
            if (!response.ok) {
                if (response.status === 401 || response.status === 403) throw new Error('관리자 로그인 후 다시 조회해 주세요.');
                throw new Error('조회에 실패했습니다.');
            }
            const result = await response.json();
            if (view.controller !== controller || controller.signal.aborted) return;
            if (kind === 'order') updateRewards(result.rewards || [], params.get('reward') || '');
            view.count.textContent = (kind === 'project' ? '프로젝트 ' : '조회 주문 ') + number(result.count) + '건';
            view.body.replaceChildren();
            if (!result.rows.length) message(view, kind === 'project' ? '조건에 맞는 프로젝트가 없습니다.' : '조건에 맞는 구매이력이 없습니다.');
            else result.rows.forEach(item => (kind === 'project' ? projectRow : orderRow)(item, view.body));
            if (result.count > 0) renderPages(kind, result);
        } catch (err) {
            if (controller.signal.aborted || view.controller !== controller) return;
            view.count.textContent = '조회 실패';
            message(view, err.message || '조회 중 오류가 발생했습니다.', () => load(kind, page));
        }
    }
    function updateRewards(rewards, current) {
        const select = $('purchase-reward');
        select.replaceChildren(new Option('전체 리워드', ''));
        rewards.forEach(reward => select.add(new Option(reward, reward)));
        if (current && !rewards.includes(current)) select.add(new Option(current + ' (현재 없음)', current));
        select.value = current;
    }
    function openOrders(project) {
        selected = project;
        $('purchase-dialog-title').textContent = label(project.title);
        $('purchase-dialog-caption').textContent = '구매이력 상세 · #' + project.productId + ' · ' + label(project.maker);
        $('purchase-summary-orders').textContent = number(project.orderCount) + '건';
        $('purchase-summary-paid').textContent = number(project.paidCount) + '건';
        $('purchase-summary-amount').textContent = money(project.paidAmount);
        orderForm.reset();
        updateRewards([], '');
        orderForm.elements.namedItem('to').setCustomValidity('');
        // Carry the applied status filter from the project list (including dashboard shortcuts).
        orderForm.elements.namedItem('payment').value = state.project.params.get('payment') || '';
        dialog.showModal();
        submit('order');
    }
    for (const kind of ['project', 'order']) {
        const form = state[kind].form;
        form.addEventListener('submit', event => {
            event.preventDefault();
            submit(kind);
        });
        form.querySelector('.purchase-reset').addEventListener('click', () => {
            form.reset();
            if (kind === 'order') form.elements.namedItem('to').setCustomValidity('');
            submit(kind);
        });
        form.querySelectorAll('select').forEach(select => select.addEventListener('change', () => submit(kind)));
    }
    for (const date of ['from', 'to']) {
        orderForm.elements.namedItem(date).addEventListener('input', () => {
            orderForm.elements.namedItem('to').setCustomValidity('');
        });
    }
    $('purchase-refresh').addEventListener('click', () => submit('project'));
    dialog.addEventListener('close', () => {
        if (state.order.controller) state.order.controller.abort();
        state.order.body.replaceChildren();
        state.order.pages.replaceChildren();
        selected = null;
    });
    window.AdminPurchaseHistory = { activate: () => submit('project') };
    // Keep the existing analytics shortcut contract without touching the shared chart file.
    window.filterFinanceOrders = () => {
        projectForm.elements.namedItem('stage').value = '';
        submit('project');
    };
}());
