(() => {
    const openButton = document.getElementById('popularKeywordOpen');
    const closeButton = document.getElementById('popularKeywordClose');
    const panel = document.getElementById('popularKeywordPanel');
    const list = document.getElementById('popularKeywordList');
    const roll = document.getElementById('popularKeywordRoll');
    if (!openButton || !closeButton || !panel || !list || !roll) return;

    const ROLL_MS = 3000;
    const REFRESH_MS = (Number(document.getElementById('popularKeywords')?.dataset.refreshSeconds) || 30 * 60) * 1000;
    const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
    let entries = [];
    let index = 0;
    let refreshing = false;
    let lastRefreshBucket = Math.floor(Date.now() / REFRESH_MS);

    function renderRoll(animate = false) {
        const previous = roll.firstElementChild;
        const row = document.createElement('span');
        row.className = 'popular-keyword-roll-row';
        const entry = entries[index];
        if (entry) {
            const rank = document.createElement('span');
            rank.className = 'popular-rank';
            rank.textContent = String(index + 1);
            row.append(rank);
        }
        const term = document.createElement('span');
        term.className = 'popular-term';
        term.textContent = entry || '집계 중';
        row.append(term);
        roll.replaceChildren(row);

        if (animate && !reducedMotion.matches && previous && row.animate) {
            previous.setAttribute('aria-hidden', 'true');
            roll.prepend(previous);
            const motion = { duration: 320, easing: 'ease-out' };
            const leaving = previous.animate([
                { transform: 'translateY(0)', opacity: 1 },
                { transform: 'translateY(-100%)', opacity: 0 }
            ], motion);
            row.animate([
                { transform: 'translateY(100%)', opacity: 0 },
                { transform: 'translateY(0)', opacity: 1 }
            ], motion);
            leaving.onfinish = () => previous.remove();
        }
    }

    function readEntries() {
        entries = Array.from(list.querySelectorAll('.popular-keyword-option .popular-term'),
            term => term.textContent.trim());
        index = 0;
        renderRoll();
    }

    function fitPanel() {
        if (panel.hidden) return;
        const anchor = openButton.getBoundingClientRect();
        const viewportWidth = document.documentElement.clientWidth;
        const panelWidth = panel.offsetWidth;
        const left = Math.max(12, Math.min(anchor.left, viewportWidth - panelWidth - 12));
        panel.style.setProperty('--popular-panel-offset', `${left - anchor.left}px`);
        panel.style.setProperty('--popular-panel-height', `${Math.max(0, window.innerHeight - anchor.bottom - 26)}px`);
    }

    // 열기 버튼이나 외부 클릭으로는 접지 않는다. 닫기는 하단 버튼에서만 처리한다.
    openButton.addEventListener('click', () => {
        if (!panel.hidden) return;
        panel.hidden = false;
        openButton.setAttribute('aria-expanded', 'true');
        fitPanel();
    });

    window.addEventListener('resize', fitPanel);

    closeButton.addEventListener('click', () => {
        panel.hidden = true;
        openButton.setAttribute('aria-expanded', 'false');
        openButton.focus({ preventScroll: true });
    });

    // 목록의 부모에 이벤트를 등록하여 30분 갱신 후에도 검색이 가능하다.
    list.addEventListener('click', event => {
        const option = event.target.closest('.popular-keyword-option');
        if (!option || !list.contains(option)) return;
        quickSearchByKeyword(option.querySelector('.popular-term').textContent.trim());
    });

    async function refreshPopularKeywords() {
        if (refreshing || document.hidden) return;
        refreshing = true;
        try {
            const response = await fetch('Main.wa?partial=popularKeywords', { cache: 'no-store' });
            if (!response.ok) throw new Error('검색어 순위 조회 실패');

            const template = document.createElement('template');
            template.innerHTML = await response.text();
            const result = template.content.firstElementChild;
            if (!result?.matches('.popular-keyword-results')) {
                throw new Error('검색어 순위 응답 형식 오류');
            }

            const focusedTerm = list.contains(document.activeElement)
                ? document.activeElement.querySelector('.popular-term')?.textContent.trim()
                : null;
            list.replaceChildren(result);
            readEntries();
            lastRefreshBucket = Math.floor(Date.now() / REFRESH_MS);
            if (focusedTerm) {
                const next = Array.from(list.querySelectorAll('.popular-keyword-option'))
                    .find(option => option.querySelector('.popular-term').textContent.trim() === focusedTerm);
                (next || closeButton).focus({ preventScroll: true });
            }
        } catch (error) {
            // 갱신 실패 시 기존 목록을 유지한다.
            console.warn(error);
        } finally {
            refreshing = false;
        }
    }

    readEntries();
    setInterval(() => {
        if (!panel.hidden || entries.length < 2 || document.hidden) return;
        index = (index + 1) % entries.length;
        renderRoll(true);
    }, ROLL_MS);
    function scheduleNextRefresh() {
        const delay = REFRESH_MS - Date.now() % REFRESH_MS;
        setTimeout(() => {
            scheduleNextRefresh();
            if (Math.floor(Date.now() / REFRESH_MS) !== lastRefreshBucket) refreshPopularKeywords();
        }, delay);
    }
    document.addEventListener('visibilitychange', () => {
        if (!document.hidden && Math.floor(Date.now() / REFRESH_MS) !== lastRefreshBucket) refreshPopularKeywords();
    });
    scheduleNextRefresh();
})();
