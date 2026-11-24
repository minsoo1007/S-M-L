(() => {
    const card = document.getElementById('projectRanking');
    const list = document.getElementById('rankingList');
    if (!card || !list || !list.firstElementChild) return;
    const buttons = card.querySelectorAll('button[data-metric]');
    const timestamp = card.querySelector('.ranking-time');
    const status = card.querySelector('.ranking-status');
    const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
    const refreshInterval = (Number(card.dataset.refreshSeconds) || 60) * 1000;
    let metric = list.firstElementChild.dataset.rankingMetric;
    let pending;
    let lastAttemptBucket = Math.floor(Date.now() / refreshInterval);

    function play(element, keyframes, options) {
        if (!element?.animate || reducedMotion.matches || document.hidden) return;
        element.animate(keyframes, options);
    }

    function revealRows(result) {
        const rows = [...result.querySelectorAll('.rank-item')];
        if (!rows.length) {
            play(result, [{ opacity: 0.35 }, { opacity: 1 }], { duration: 300, easing: 'ease-out' });
            return;
        }
        rows.forEach((row, index) => play(row, [
            { transform: 'translateY(12px)', opacity: 0 },
            { transform: 'translateY(0)', opacity: 1 }
        ], { duration: 380, delay: index * 55, easing: 'ease-out', fill: 'backwards' }));
    }

    function renderRanking(incoming, animateRefresh) {
        const current = list.firstElementChild;
        const items = [...incoming.querySelectorAll('.rank-item')];
        const existing = [...current.querySelectorAll('.rank-item')];
        if (incoming.dataset.rankingMetric !== metric || !existing.length || !items.length) {
            const changed = incoming.dataset.rankingMetric !== metric || incoming.textContent.trim() !== current.textContent.trim();
            if (changed) {
                current.replaceWith(incoming);
                if (animateRefresh) revealRows(incoming);
            } else {
                current.dataset.rankingTime = incoming.dataset.rankingTime;
            }
            return;
        }

        const oldRows = new Map(existing.map((row) => [row.dataset.productId, row]));
        const oldPositions = new Map();
        if (animateRefresh) {
            existing.forEach((row) => oldPositions.set(row, row.getBoundingClientRect().top));
        }
        existing.forEach(row => row.getAnimations?.().forEach(animation => animation.cancel()));
        const focusedRow = document.activeElement;
        const changedRows = new Set();
        const rows = items.map((item, index) => {
            const id = item.dataset.productId;
            const row = oldRows.get(id) || item;
            if (row !== item) {
                for (const selector of ['.rank-num', '.rank-title', '.rank-meta']) {
                    const cell = row.querySelector(selector);
                    const value = item.querySelector(selector).textContent;
                    if (cell.textContent !== value) {
                        cell.textContent = value;
                        changedRows.add(row);
                    }
                }
            }
            oldRows.delete(id);
            if (current.children[index] !== row) current.insertBefore(row, current.children[index] || null);
            return row;
        });
        oldRows.forEach((row) => row.remove());
        current.dataset.rankingTime = incoming.dataset.rankingTime;
        if (rows.includes(focusedRow) && document.activeElement !== focusedRow) {
            focusedRow.focus({ preventScroll: true });
        }

        if (animateRefresh) {
            const movements = rows.map((row) => oldPositions.get(row) - row.getBoundingClientRect().top);
            rows.forEach((row, index) => {
                if (!oldPositions.has(row)) {
                    play(row, [{ transform: 'translateY(12px)', opacity: 0 }, { transform: 'translateY(0)', opacity: 1 }],
                        { duration: 380, easing: 'ease-out' });
                } else if (Math.abs(movements[index]) > 0.5) {
                    play(row, [{ transform: `translateY(${movements[index]}px)` }, { transform: 'translateY(0)' }],
                        { duration: 520, easing: 'cubic-bezier(.2,.8,.2,1)' });
                } else if (changedRows.has(row)) {
                    play(row, [{ backgroundColor: '#e6fcf5' }, { backgroundColor: 'transparent' }],
                        { duration: 650, easing: 'ease-out' });
                }
            });
        }
    }

    async function refreshRanking(nextMetric, automatic = false) {
        if (automatic && (document.hidden || pending)) return;
        const controller = new AbortController();
        const request = { controller, metric: nextMetric };
        pending?.controller.abort();
        pending = request;
        lastAttemptBucket = Math.floor(Date.now() / refreshInterval);
        const timeout = window.setTimeout(() => controller.abort(), 10000);
        status.hidden = true;
        const url = new URL('Main.wa', window.location.href);
        url.search = new URLSearchParams({ partial: 'ranking', metric: nextMetric });

        try {
            const response = await fetch(url, { signal: controller.signal, cache: 'no-store' });
            if (!response.ok) throw new Error('Ranking request failed');

            const template = document.createElement('template');
            template.innerHTML = await response.text();
            if (controller.signal.aborted) return;
            const incoming = template.content.firstElementChild;
            if (!incoming?.matches('.ranking-result') || incoming.dataset.rankingMetric !== nextMetric || !incoming.dataset.rankingTime) {
                throw new Error('Invalid ranking response');
            }

            renderRanking(incoming, !reducedMotion.matches && !document.hidden);
            metric = nextMetric;
            buttons.forEach((button) => button.setAttribute('aria-pressed', button.dataset.metric === metric));
            const previousTime = timestamp.textContent;
            timestamp.textContent = `${incoming.dataset.rankingTime} 기준`;
            if (timestamp.textContent !== previousTime) {
                play(timestamp, [{ opacity: 0.25 }, { opacity: 1 }], { duration: 450, easing: 'ease-out' });
            }
        } catch (error) {
            if (pending === request) {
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
            refreshRanking(metric, true);
        }, delay);
    }

    buttons.forEach((button) => button.addEventListener('click', () => {
        if (button.dataset.metric !== metric || pending) refreshRanking(button.dataset.metric);
    }));
    document.addEventListener('visibilitychange', () => {
        if (!document.hidden && Math.floor(Date.now() / refreshInterval) !== lastAttemptBucket) {
            refreshRanking(metric, true);
        }
    });
    revealRows(list.firstElementChild);
    scheduleNextRefresh();
})();
