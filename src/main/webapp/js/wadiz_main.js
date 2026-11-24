const RECENT_KW_KEY = 'sml_recent_keywords';
const ALARM_STORAGE_KEY = 'sml_coming_soon_alarms';
const projectTypeNav = document.getElementById('projectTypeNav');
const projectCategoryNav = document.querySelector('.quick-category');
const projectSortForm = document.getElementById('sortForm');
const projectSort = projectSortForm.elements.namedItem('sort');
const projectSortType = projectSortForm.elements.namedItem('type');
const projectListError = document.getElementById('projectListError');
const projectSortCategory = projectSortForm.elements.namedItem('category');
let appliedProjectSort = projectSort.value;
let pendingProjectRequest;

projectTypeNav.addEventListener('click', (event) => {
    const link = event.target.closest('a');
    if (!link || event.button !== 0 || event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) {
        return;
    }
    event.preventDefault();
    const pageUrl = new URL(link.href);
    pageUrl.searchParams.set('category', pendingProjectRequest?.category ?? projectSortCategory.value);
    pageUrl.searchParams.set('sort', projectSort.value);
    updateProjectList(pageUrl);
});

projectCategoryNav.addEventListener('click', (event) => {
    const link = event.target.closest('a.qc-item');
    if (!link || event.button !== 0 || event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) {
        return;
    }
    event.preventDefault();
    const pageUrl = new URL(link.href);
    pageUrl.searchParams.set('keyword', projectSortForm.elements.namedItem('keyword').value);
    pageUrl.searchParams.set('type', pendingProjectRequest?.type ?? projectSortType.value);
    pageUrl.searchParams.set('sort', projectSort.value);
    updateProjectList(pageUrl);
});

projectSort.addEventListener('change', () => projectSortForm.requestSubmit());
projectSortForm.addEventListener('submit', (event) => {
    event.preventDefault();
    const pageUrl = new URL(projectSortForm.action);
    const filters = new URLSearchParams(new FormData(projectSortForm));

    if (pendingProjectRequest) {
        filters.set('type', pendingProjectRequest.type);
        filters.set('category', pendingProjectRequest.category);
    }

    pageUrl.search = filters.toString();
    updateProjectList(pageUrl);
});

async function updateProjectList(pageUrl) {
    const category = pageUrl.searchParams.get('category') || 'ALL';
    const type = pageUrl.searchParams.get('type');
    const sort = pageUrl.searchParams.get('sort');
    pendingProjectRequest?.controller.abort();
    pendingProjectRequest = undefined;
    projectListError.hidden = true;

    if (
        category === projectSortCategory.value &&
        type === projectSortType.value &&
        sort === appliedProjectSort
    ) {
        return;
    }

    const controller = new AbortController();
    pendingProjectRequest = { controller, type, category };
    const listUrl = new URL(pageUrl);
    listUrl.searchParams.set('partial', 'projects');

    try {
        const response = await fetch(listUrl, { signal: controller.signal });
        if (!response.ok) {
            throw new Error('Project list request failed');
        }

        const template = document.createElement('template');
        template.innerHTML = await response.text();
        if (controller.signal.aborted) {
            return;
        }

        const grid = template.content.firstElementChild;
        if (!grid?.matches('#projectGrid[data-count]')) {
            throw new Error('Project list response is missing the grid');
        }

        document.getElementById('projectGrid').replaceWith(grid);
        document.getElementById('projectCount').textContent = grid.dataset.count;
        projectTypeNav.querySelectorAll('a').forEach((tab) => {
            const tabUrl = new URL(tab.href);
            const isActive = tabUrl.searchParams.get('type') === type;
            tab.classList.toggle('active', isActive);
            tab.setAttribute('aria-current', isActive);
            tabUrl.searchParams.set('sort', sort);
            tabUrl.searchParams.set('category', category);
            tab.href = tabUrl.href;
        });

        document.querySelector('#mainSearchForm input[name="type"]').value = type;
        document.querySelector('#mainSearchForm input[name="sort"]').value = sort;

        projectSortType.value = type;
        projectSortCategory.value = category;
        document.querySelector('#mainSearchForm input[name="category"]').value = category;

        appliedProjectSort = sort;

        document.querySelectorAll('.quick-category a.qc-item').forEach((item) => {
            const categoryUrl = new URL(item.href);
            const isActive = categoryUrl.searchParams.get('category') === category;
            item.classList.toggle('active', isActive);
            categoryUrl.searchParams.set('type', type);
            categoryUrl.searchParams.set('sort', sort);
            item.href = categoryUrl.href;
        });
        history.replaceState(history.state, '', pageUrl);
    } catch (error) {
        if (!controller.signal.aborted) {
            projectSort.value = appliedProjectSort;
            projectListError.hidden = false;
        }
    } finally {
        if (pendingProjectRequest?.controller === controller) {
            pendingProjectRequest = undefined;
        }
    }
}

window.addEventListener('DOMContentLoaded', () => {
    const currentKw = document.getElementById('mainSearchInput').value.trim();
    if (currentKw) {
        saveRecentKeyword(currentKw);
    }
    renderRecentKeywords();
    initComingSoonAlarms();
    startHeroAutoplay();

    const listBox = document.getElementById('wingRecentList');
    const countEl = document.getElementById('wingRecentCount');
    if (listBox) {
        let recent = [];
        try {
            recent = JSON.parse(localStorage.getItem('sml_recent_projects') || '[]');
        } catch (e) {}
        countEl.textContent = recent.length;
        if (recent.length === 0) {
            listBox.innerHTML = '<div class="wing-recent-empty">최근 본 상품이<br>없습니다</div>';
        } else {
            listBox.innerHTML = recent.slice(0, 3).map(item => `
                <a href="Detail.wa?id=${item.id}" class="wing-thumb-item" title="${item.title}">
                    <img src="${item.thumb}" onerror="this.src='https://placehold.co/100x80/f1f3f5/adb5bd?text=S-M-L';">
                </a>
            `).join('');
        }
    }
});

// 스마트 검색창 로직
function openSearchDropdown() {
    renderRecentKeywords();
    const layer = document.getElementById('searchDropdownLayer');
    if (layer) layer.classList.add('active');
}

document.addEventListener('click', (e) => {
    const form = document.getElementById('mainSearchForm');
    const layer = document.getElementById('searchDropdownLayer');
    if (form && layer && !form.contains(e.target)) {
        layer.classList.remove('active');
    }
});

function getRecentKeywords() {
    try {
        return JSON.parse(localStorage.getItem(RECENT_KW_KEY) || '[]');
    } catch (e) {
        return [];
    }
}

function saveRecentKeyword(kw) {
    if (!kw) return;
    let list = getRecentKeywords().filter(item => item !== kw);
    list.unshift(kw);
    if (list.length > 6) list = list.slice(0, 6);
    localStorage.setItem(RECENT_KW_KEY, JSON.stringify(list));
}

function renderRecentKeywords() {
    const box = document.getElementById('recentKeywordListBox');
    if (!box) return;
    const list = getRecentKeywords();
    if (list.length === 0) {
        box.innerHTML = '<div class="recent-kw-empty">최근 검색 내역이 없습니다.</div>';
        return;
    }
    box.replaceChildren();
    list.forEach(kw => {
        const row = document.createElement('div');
        row.className = 'recent-kw-item';
        const item = document.createElement('span');
        item.className = 'recent-kw-text';
        item.textContent = '🔍 ' + kw;
        item.addEventListener('click', () => quickSearchByKeyword(kw));
        const remove = document.createElement('span');
        remove.className = 'recent-kw-del';
        remove.title = '삭제';
        remove.textContent = '×';
        remove.addEventListener('click', event => deleteOneRecentKeyword(event, kw));
        row.append(item, remove);
        box.append(row);
    });
}

function deleteOneRecentKeyword(e, kw) {
    e.stopPropagation();
    const list = getRecentKeywords().filter(item => item !== kw);
    localStorage.setItem(RECENT_KW_KEY, JSON.stringify(list));
    renderRecentKeywords();
}

function clearAllRecentKeywords(e) {
    e.stopPropagation();
    localStorage.removeItem(RECENT_KW_KEY);
    renderRecentKeywords();
}

function quickSearchByKeyword(kw) {
    saveRecentKeyword(kw);
    const inp = document.getElementById('mainSearchInput');
    inp.value = kw;
    document.getElementById('mainSearchForm').submit();
}

function handleSearchSubmit() {
    const val = document.getElementById('mainSearchInput').value.trim();
    if (val) saveRecentKeyword(val);
}

// 오픈예정 알림 로직
function getSubscribedAlarms() {
    try {
        return JSON.parse(localStorage.getItem(ALARM_STORAGE_KEY) || '[]');
    } catch (e) {
        return [];
    }
}

function initComingSoonAlarms() {
    const subs = getSubscribedAlarms();
    document.querySelectorAll('.btn-coming-alarm').forEach(btn => {
        const id = parseInt(btn.id.replace('alarmBtn_', ''), 10);
        const base = parseInt(btn.getAttribute('data-base'), 10);
        if (subs.includes(id)) {
            btn.classList.add('subscribed');
            btn.innerHTML = '✔ 오픈 알림 신청 완료 (' + (base + 1).toLocaleString() + '명 대기중)';
        }
    });
}

function toggleComingSoonAlarm(id, title) {
    let subs = getSubscribedAlarms();
    const btn = document.getElementById('alarmBtn_' + id);
    const base = parseInt(btn.getAttribute('data-base'), 10);

    if (subs.includes(id)) {
        subs = subs.filter(x => x !== id);
        btn.classList.remove('subscribed');
        btn.innerHTML = '🔔 오픈 알림 신청 (' + base.toLocaleString() + '명 대기중)';
        showComingToast('알림 신청이 취소되었습니다.');
    } else {
        subs.push(id);
        btn.classList.add('subscribed');
        btn.innerHTML = '✔ 오픈 알림 신청 완료 (' + (base + 1).toLocaleString() + '명 대기중)';
        showComingToast('🔔 [' + title + '] 오픈 알림 신청이 완료되었습니다!');
    }
    localStorage.setItem(ALARM_STORAGE_KEY, JSON.stringify(subs));
}

let comingToastTimer = null;
function showComingToast(msg) {
    const toast = document.getElementById('comingSoonToast');
    if (!toast) return;
    toast.textContent = msg;
    toast.classList.add('show');
    if (comingToastTimer) clearTimeout(comingToastTimer);
    comingToastTimer = setTimeout(() => {
        toast.classList.remove('show');
    }, 3000);
}

function toggleWish(event, btn, productId) {
    event.stopPropagation();
    event.preventDefault();

    btn.classList.toggle('active');
    const icon = btn.querySelector('i');
    if (btn.classList.contains('active')) {
        icon.className = 'fa-solid fa-heart';
    } else {
        icon.className = 'fa-regular fa-heart';
    }

    fetch('Wish.wa?mode=toggle&ajax=1&product_id=' + productId, {
        method: 'POST'
    })
    .then(response => response.text())
    .then(data => console.log('찜 DB 동기화 성공:', data))
    .catch(error => console.error('찜 DB 동기화 에러:', error));
}

// 메인 히어로 배너 슬라이더 제어
let currentHeroIdx = 0;
const heroSlides = document.querySelectorAll('.hero-slide-item');
const heroDots = document.querySelectorAll('.hero-dot');
let heroAutoplayTimer = null;

function showHeroSlide(idx) {
    if (!heroSlides.length) return;
    if (idx >= heroSlides.length) currentHeroIdx = 0;
    else if (idx < 0) currentHeroIdx = heroSlides.length - 1;
    else currentHeroIdx = idx;

    heroSlides.forEach((slide, i) => {
        slide.classList.toggle('active', i === currentHeroIdx);
    });
    heroDots.forEach((dot, i) => {
        dot.classList.toggle('active', i === currentHeroIdx);
    });
}

function moveHeroSlide(step) {
    showHeroSlide(currentHeroIdx + step);
    resetHeroAutoplay();
}

function currentHeroSlide(idx) {
    showHeroSlide(idx);
    resetHeroAutoplay();
}

function startHeroAutoplay() {
    if (heroAutoplayTimer) clearInterval(heroAutoplayTimer);
    heroAutoplayTimer = setInterval(() => {
        showHeroSlide(currentHeroIdx + 1);
    }, 2000);
}

function stopHeroAutoplay() {
    if (heroAutoplayTimer) clearInterval(heroAutoplayTimer);
}

function resetHeroAutoplay() {
    startHeroAutoplay();
}

async function refreshRealtimeRanking() {
    const btn = document.getElementById('btnRefreshRanking');
    const icon = document.getElementById('rankingRefreshIcon');
    const listEl = document.getElementById('rankingList');
    const timeEl = document.querySelector('#projectRanking .ranking-time');
    const activeBtn = document.querySelector('#projectRanking .ranking-filters button[aria-pressed="true"]');
    const activeMetric = activeBtn ? activeBtn.dataset.metric : 'views';

    if (btn) btn.disabled = true;
    if (icon) icon.classList.add('ranking-spinning');

    try {
        const url = new URL(window.location.href);
        url.searchParams.set('_t', Date.now());

        const res = await fetch(url.toString(), { cache: 'no-store' });
        const html = await res.text();
        const doc = new DOMParser().parseFromString(html, 'text/html');

        const newList = doc.getElementById('rankingList');
        if (newList && listEl) {
            listEl.innerHTML = newList.innerHTML;
        }

        if (timeEl) {
            const now = new Date();
            const hh = String(now.getHours()).padStart(2, '0');
            const mm = String(now.getMinutes()).padStart(2, '0');
            timeEl.textContent = hh + ':' + mm + ' 기준';
        }

        if (activeMetric === 'rate') {
            const viewsBtn = document.querySelector('#projectRanking .ranking-filters button[data-metric="views"]');
            const rateBtn = document.querySelector('#projectRanking .ranking-filters button[data-metric="rate"]');
            if (viewsBtn && rateBtn) {
                viewsBtn.click();
                rateBtn.click();
            }
        }
    } catch (e) {
        console.error('실시간 랭킹 새로고침 실패:', e);
    } finally {
        setTimeout(() => {
            if (icon) icon.classList.remove('ranking-spinning');
            if (btn) btn.disabled = false;
        }, 400);
    }
}