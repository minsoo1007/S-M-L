(() => {
    const card = document.getElementById('projectRanking');
    const list = document.getElementById('rankingList');
    const buttons = card.querySelectorAll('button[data-metric]');
    const timestamp = card.querySelector('.ranking-time');
    const status = card.querySelector('.ranking-status');
    const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
    const refreshInterval = Number(card.dataset.refreshSeconds) * 1000;
    let metric = list.firstElementChild.dataset.rankingMetric;
    let pending;

    function fadeRanking() {
        list.firstElementChild.animate([{ opacity: 0.86 }, { opacity: 1 }], { duration: 230, easing: 'ease-out' });
    }

    function renderRanking(incoming, animateRefresh) {
        const current = list.firstElementChild;
        const items = [...incoming.querySelectorAll('.rank-item')];
        const existing = [...current.querySelectorAll('.rank-item')];
        if (incoming.dataset.rankingMetric !== metric || !existing.length || !items.length) {
            if (incoming.dataset.rankingMetric !== metric || incoming.textContent.trim() !== current.textContent.trim()) {
                current.replaceWith(incoming);
            }
            if (animateRefresh) fadeRanking();
            return;
        }

        const oldRows = new Map(existing.map((row) => [row.dataset.productId, row]));
        const oldPositions = new Map();
        if (animateRefresh) {
            existing.forEach((row) => oldPositions.set(row, row.getBoundingClientRect().top));
        }
        const focusedRow = document.activeElement;
        const rows = items.map((item, index) => {
            const id = item.dataset.productId;
            const row = oldRows.get(id) || item;
            if (row !== item) {
                for (const selector of ['.rank-num', '.rank-title', '.rank-meta']) {
                    const cell = row.querySelector(selector);
                    const value = item.querySelector(selector).textContent;
                    if (cell.textContent !== value) cell.textContent = value;
                }
            }
            oldRows.delete(id);
            if (current.children[index] !== row) current.insertBefore(row, current.children[index] || null);
            return row;
        });
        oldRows.forEach((row) => row.remove());
        if (rows.includes(focusedRow) && document.activeElement !== focusedRow) {
            focusedRow.focus({ preventScroll: true });
        }

        if (animateRefresh) {
            const movements = rows.map((row) => oldPositions.get(row) - row.getBoundingClientRect().top);
            let animatedRow = false;
            rows.forEach((row, index) => {
                if (!oldPositions.has(row)) {
                    row.animate([{ opacity: 0 }, { opacity: 1 }], { duration: 170, easing: 'ease-out' });
                    animatedRow = true;
                } else if (Math.abs(movements[index]) > 0.5) {
                    row.animate([{ transform: `translateY(${movements[index]}px)` }, { transform: 'translateY(0)' }],
                        { duration: 250, easing: 'ease-out' });
                    animatedRow = true;
                }
            });
            if (!animatedRow) fadeRanking();
        }
    }

    async function refreshRanking(nextMetric, automatic = false) {
        const controller = new AbortController();
        const request = { controller, metric: nextMetric, animate: automatic || pending?.animate === true };
        pending?.controller.abort();
        pending = request;
        const timeout = window.setTimeout(() => controller.abort(), 10000);
        status.hidden = true;
        const url = new URL('Main.wa', window.location.href);
        url.search = new URLSearchParams({ partial: 'ranking', metric: nextMetric });

        try {
            const response = await fetch(url, { signal: controller.signal });
            if (!response.ok) throw new Error('Ranking request failed');

            const template = document.createElement('template');
            template.innerHTML = await response.text();
            if (controller.signal.aborted) return;
            const incoming = template.content.firstElementChild;
            if (!incoming?.matches('.ranking-result') || incoming.dataset.rankingMetric !== nextMetric || !incoming.dataset.rankingTime) {
                throw new Error('Invalid ranking response');
            }

            renderRanking(incoming, request.animate && !reducedMotion.matches);
            metric = nextMetric;
            buttons.forEach((button) => button.setAttribute('aria-pressed', button.dataset.metric === metric));
            timestamp.textContent = `${incoming.dataset.rankingTime} 기준`;
        } catch (error) {
            if (pending === request && nextMetric !== metric) {
                status.textContent = '랭킹을 불러오지 못했습니다. 다시 시도해 주세요.';
                status.hidden = false;
            }
        } finally {
            window.clearTimeout(timeout);
            if (pending === request) {
                pending = undefined;
            }
        }
    }

    function scheduleNextRefresh() {
        const delay = refreshInterval - Date.now() % refreshInterval;
        window.setTimeout(() => {
            scheduleNextRefresh();
            refreshRanking(pending?.metric ?? metric, true);
        }, delay);
    }

    buttons.forEach((button) => button.addEventListener('click', () => {
        if (button.dataset.metric !== metric || pending) refreshRanking(button.dataset.metric);
    }));
    scheduleNextRefresh();
})();
