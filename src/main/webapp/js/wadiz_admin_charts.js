(function () {
    'use strict';

    const number = new Intl.NumberFormat('ko-KR');
    const compact = new Intl.NumberFormat('ko-KR', { maximumFractionDigits: 2 });
    const stages = [
        ['PENDING', '심사 대기', '#f59e0b'],
        ['EDIT', '수정 신청·권한', '#fbbf24'],
        ['CANCEL_REQ', '취소 신청', '#f97316'],
        ['RECRUITING', '모집 진행', '#0d9488'],
        ['CLOSING', '마감 판정 대기', '#60a5fa'],
        ['SUCCESS', '성공 마감', '#2563eb'],
        ['FAILED', '실패 마감', '#ef4444'],
        ['INACTIVE', '반려·취소', '#94a3b8'],
        ['OTHER', '기타·미분류', '#cbd5e1']
    ];
    const amounts = value => number.format(value) + '원';
    const counts = value => number.format(value) + '건';

    function moneyTick(value) {
        const magnitude = Math.abs(value);
        if (magnitude >= 100000000) return compact.format(value / 100000000) + '억원';
        if (magnitude >= 10000) return compact.format(value / 10000) + '만원';
        return amounts(value);
    }

    function commonOptions() {
        return {
            responsive: true,
            maintainAspectRatio: false,
            animation: false,
            plugins: { legend: { display: false } }
        };
    }

    function trendConfig(rows, expanded) {
        const options = commonOptions();
        options.interaction = { mode: 'index', intersect: false };
        options.plugins.legend = { display: true, position: 'top', labels: { usePointStyle: true } };
        options.plugins.tooltip = { callbacks: { label(context) {
            const row = rows[context.dataIndex];
            const count = context.datasetIndex === 0 ? row.applicationOrders : row.paymentOrders;
            return context.dataset.label + ': ' + amounts(context.parsed.y) + ' (' + counts(count) + ')';
        } } };
        options.scales = {
            x: { ticks: { autoSkip: true, maxTicksLimit: expanded ? 16 : 9, maxRotation: 0 }, grid: { display: false } },
            y: { beginAtZero: true, ticks: { callback: moneyTick }, title: { display: true, text: '금액' } }
        };
        return {
            type: 'line',
            data: {
                labels: rows.map(row => row.date),
                datasets: [
                    { label: '유효 신청액', data: rows.map(row => row.applicationAmount), borderColor: '#0d9488', backgroundColor: '#0d9488', pointRadius: rows.length > 60 ? 0 : 3, pointHoverRadius: 5, tension: 0.15, borderWidth: 2 },
                    { label: '정상 결제액', data: rows.map(row => row.paymentAmount), borderColor: '#2563eb', backgroundColor: '#2563eb', borderDash: [5, 3], pointRadius: rows.length > 60 ? 0 : 3, pointHoverRadius: 5, tension: 0.15, borderWidth: 2 }
                ]
            },
            options
        };
    }

    function horizontalOptions(isMoney, expanded) {
        const options = commonOptions();
        options.indexAxis = 'y';
        options.scales = {
            x: { beginAtZero: true, ticks: isMoney ? { callback: moneyTick } : { precision: 0, callback: value => number.format(value) } },
            y: {
                grid: { display: false }, ticks: { autoSkip: false, callback(value) {
                    const label = this.getLabelForValue(value);
                    const limit = expanded ? 32 : 13;
                    return label.length > limit ? label.slice(0, limit) + '…' : label;
                } }
            }
        };
        return options;
    }

    function projectConfig(projects, expanded) {
        const values = stages.map(stage => Number(projects[stage[0]] || 0));
        const total = values.reduce((sum, value) => sum + value, 0);
        const options = horizontalOptions(false, expanded);
        options.plugins.tooltip = { callbacks: { label(context) {
            const value = context.parsed.x;
            return counts(value) + ' (전체의 ' + compact.format(total ? value / total * 100 : 0) + '%)';
        } } };
        return { type: 'bar', data: { labels: stages.map(stage => stage[1]), datasets: [{ label: '프로젝트', data: values, backgroundColor: stages.map(stage => stage[2]), borderRadius: 4, maxBarThickness: 24 }] }, options };
    }

    function categoryConfig(rows, expanded) {
        const options = horizontalOptions(true, expanded);
        options.plugins.tooltip = { callbacks: { label(context) {
            return '정상 결제액: ' + amounts(context.parsed.x) + ' (' + counts(rows[context.dataIndex].paymentOrders) + ')';
        } } };
        return { type: 'bar', data: { labels: rows.map(row => row.category), datasets: [{ label: '정상 결제액', data: rows.map(row => row.paymentAmount), backgroundColor: '#2563eb', borderRadius: 4, maxBarThickness: 24 }] }, options };
    }

    const configs = { trend: trendConfig, projects: projectConfig, categories: categoryConfig };
    let payload = {};
    try {
        const source = document.getElementById('adminChartData');
        if (source) payload = JSON.parse(source.textContent);
    } catch (error) {
        console.error('관리자 차트 데이터 파싱 실패', error);
    }

    function emptyReason(key, data) {
        if (data == null) return { error: true, text: '집계 실패 · 새로고침 후 다시 확인해 주세요.' };
        if (key === 'trend' && !data.some(row => row.applicationOrders > 0 || row.paymentOrders > 0)) return { error: false, text: '선택 기간에 유효 신청 또는 정상 결제 데이터가 없습니다.' };
        if (key === 'projects' && !stages.some(stage => Number(data[stage[0]]) > 0)) return { error: false, text: '집계할 프로젝트가 없습니다.' };
        if (key === 'categories' && data.length === 0) return { error: false, text: '선택 기간에 정상 결제 데이터가 없습니다.' };
        if (typeof window.Chart !== 'function') return { error: true, text: '차트 라이브러리를 불러오지 못했습니다. 연결 상태를 확인해 주세요.' };
        return null;
    }

    function chartHeight(key, expanded) {
        if (key === 'trend') return expanded ? 'min(59vh, 650px)' : '300px';
        const rows = key === 'projects' ? stages.length : payload.categories.length;
        return Math.max(expanded ? 300 : 280, rows * (expanded ? 42 : 30) + 65) + 'px';
    }

    const instances = new Map();
    const dialog = document.getElementById('adminChartDialog');
    const dialogCanvas = document.getElementById('adminChartDialogCanvas');
    let expandedChart = null;
    let returnFocus = null;

    function expand(key, card) {
        if (!dialog || dialog.open || !instances.has(key)) return;
        const title = card.querySelector('.adm-card-title').textContent;
        const period = card.querySelector('.adm-pill').textContent;
        const note = card.querySelector('.adm-chart-note').textContent;
        document.getElementById('adminChartDialogTitle').textContent = title + ' · ' + period;
        document.getElementById('adminChartDialogNote').textContent = note;
        dialogCanvas.setAttribute('aria-label', title + ' 확대 차트');
        document.getElementById('adminChartDialogContainer').style.height = chartHeight(key, true);
        returnFocus = card.querySelector('[data-chart-expand]');
        dialog.showModal();
        try {
            expandedChart = new window.Chart(dialogCanvas, configs[key](payload[key], true));
        } catch (error) {
            console.error('차트 확대 실패', error);
            document.getElementById('adminChartDialogNote').textContent = '확대 차트를 그리지 못했습니다.';
        }
    }

    if (dialog) {
        document.getElementById('adminChartClose').addEventListener('click', () => dialog.close());
        dialog.addEventListener('click', event => {
            if (event.target === dialog) {
                const bounds = dialog.getBoundingClientRect();
                if (event.clientX < bounds.left || event.clientX > bounds.right || event.clientY < bounds.top || event.clientY > bounds.bottom) dialog.close();
            }
        });
        dialog.addEventListener('close', () => {
            if (expandedChart) expandedChart.destroy();
            expandedChart = null;
            if (returnFocus) returnFocus.focus();
            returnFocus = null;
        });
    }

    function render(panel) {
        panel.querySelectorAll('[data-admin-chart]').forEach(card => {
            const key = card.dataset.adminChart;
            if (instances.has(key)) {
                instances.get(key).resize();
                return;
            }
            const button = card.querySelector('[data-chart-expand]');
            const message = card.querySelector('[data-chart-message]');
            const viewport = card.querySelector('[data-chart-viewport]');
            const container = card.querySelector('[data-chart-canvas]');
            const canvas = container.querySelector('canvas');
            const reason = emptyReason(key, payload[key]);
            if (reason) {
                message.textContent = reason.text;
                message.classList.add(reason.error ? 'adm-chart-error' : 'adm-chart-empty');
                return;
            }
            try {
                container.style.height = chartHeight(key, false);
                viewport.hidden = false;
                message.hidden = true;
                const chart = new window.Chart(canvas, configs[key](payload[key], false));
                instances.set(key, chart);
                button.disabled = !dialog || typeof dialog.showModal !== 'function';
                if (!button.disabled) {
                    button.addEventListener('click', () => expand(key, card));
                    canvas.addEventListener('click', () => expand(key, card));
                    canvas.classList.add('adm-chart-expandable');
                }
            } catch (error) {
                console.error('관리자 차트 렌더링 실패', error);
                viewport.hidden = true;
                message.hidden = false;
                message.textContent = '차트를 표시하지 못했습니다.';
                message.classList.add('adm-chart-error');
            }
        });
    }

    // 분석 화면에서만 기존 재무 탭/필터를 호출한다. 재무 페이지 로직은 변경하지 않는다.
    function openFinance(label) {
        if (typeof window.switchTab !== 'function') return;
        window.switchTab('finance', 'fin-3');
        const select = document.getElementById('fin-pay');
        if (!select || typeof window.filterFinanceOrders !== 'function') return;
        const matching = Array.from(select.options).find(option => option.value === label);
        if (!matching) return;
        ['fin-search', 'fin-from', 'fin-to'].forEach(id => {
            const field = document.getElementById(id);
            if (field) field.value = '';
        });
        select.value = matching.value;
        window.filterFinanceOrders();
    }

    window.AdminDashboardCharts = { render, openFinance };
}());
