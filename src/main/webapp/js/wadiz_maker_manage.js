const makerManageConfig = document.body.dataset;
const makerProjectId = makerManageConfig.projectId;

function switchMakerTab(tabName) {
    if (tabName === 'payments' && !document.getElementById('pane-payments')) {
        window.location.assign('MakerManage.wa?id=' + makerProjectId + '&tab=payments');
        return;
    }
    document.querySelectorAll('.mk-nav-btn').forEach(b => b.classList.remove('active'));
    document.querySelectorAll('.mk-pane').forEach(p => p.classList.remove('active'));
    const btn = document.getElementById('nav-' + tabName);
    const pane = document.getElementById('pane-' + tabName);
    if (btn && pane) {
        btn.classList.add('active');
        pane.classList.add('active');
        const url = new URL(window.location.href);
        url.searchParams.set('tab', tabName);
        history.replaceState(null, '', url.toString());
        sessionStorage.setItem('sml_maker_tab_' + makerProjectId, tabName);
    }
}

window.addEventListener('DOMContentLoaded', () => {
    const urlTab = new URLSearchParams(window.location.search).get('tab');
    const savedTab = sessionStorage.getItem('sml_maker_tab_' + makerProjectId);
    const targetTab = urlTab || savedTab || makerManageConfig.initialTab;
    switchMakerTab(targetTab);
});

function filterCustomers() {
    const statusVal = document.getElementById('custStatusFilter').value;
    const kw = document.getElementById('custSearchInput').value.toLowerCase().trim();
    const rows = document.querySelectorAll('#customerTable tbody tr.cust-row');
    let visible = 0;
    rows.forEach(tr => {
        const st = tr.getAttribute('data-status');
        const text = tr.innerText.toLowerCase();
        const matchSt = (statusVal === 'ALL' || st === statusVal);
        const matchKw = (!kw || text.includes(kw));
        if (matchSt && matchKw) {
            tr.style.display = '';
            visible++;
        } else {
            tr.style.display = 'none';
        }
    });
    document.getElementById('custVisibleCnt').textContent = visible;
}

function copyText(txt) {
    navigator.clipboard.writeText(txt).then(() => alert('배송지 주소가 복사되었습니다.'));
}

function exportCustomersCSV() {
    const rows = document.querySelectorAll('#customerTable tr');
    let csv = '\uFEFF';
    rows.forEach(tr => {
        if (tr.style.display === 'none') return;
        const cols = Array.from(tr.querySelectorAll('th, td')).map(td => {
            const sel = td.querySelector('select');
            const val = sel ? sel.options[sel.selectedIndex].text : td.innerText;
            return '"' + val.replace(/복사/g, '').replace(/\n/g, ' ').replace(/"/g, '""').trim() + '"';
        });
        csv += cols.join(',') + '\n';
    });
    const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
    const link = document.createElement('a');
    link.href = URL.createObjectURL(blob);
    link.download = 'SML_고객배송목록_#' + makerProjectId + '.csv';
    link.click();
}

document.querySelectorAll('[data-maker-tab]').forEach(el => {
    el.addEventListener('click', event => switchMakerTab(event.currentTarget.dataset.makerTab));
});
document.querySelectorAll('form[data-maker-confirm]').forEach(form => {
    form.addEventListener('submit', event => {
        if (!confirm(event.currentTarget.dataset.makerConfirm)) event.preventDefault();
    });
});
document.querySelectorAll('[data-maker-filter]').forEach(el => {
    el.addEventListener(el.dataset.makerFilter, filterCustomers);
});
document.querySelectorAll('[data-maker-manage-action="export"]').forEach(el => el.addEventListener('click', exportCustomersCSV));
document.querySelectorAll('[data-maker-manage-action="copy-address"]').forEach(el => {
    el.addEventListener('click', event => copyText(event.currentTarget.dataset.copyAddress));
});
document.querySelectorAll('[data-maker-manage-action="ship-submit"]').forEach(el => {
    el.addEventListener('change', event => event.currentTarget.form.submit());
});
