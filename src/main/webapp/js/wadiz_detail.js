const detailPageEl = document.getElementById('detailPage');
const PRODUCT_ID = Number(detailPageEl?.dataset.productId || 0);
const BASE_UNIT_PRICE = Number(detailPageEl?.dataset.unitPrice || 25000);
const PRODUCT_TITLE = detailPageEl?.dataset.productTitle || '';
const PRODUCT_THUMB = detailPageEl?.dataset.productThumb || '';

let selectedQty = 1;

window.addEventListener('DOMContentLoaded', () => {
    try {
        const key = 'sml_recent_projects';
        let list = JSON.parse(localStorage.getItem(key) || '[]');
        const currentItem = {
            id: PRODUCT_ID,
            title: PRODUCT_TITLE,
            thumb: PRODUCT_THUMB
        };
        list = list.filter(x => x.id !== currentItem.id);
        list.unshift(currentItem);
        if (list.length > 5) list = list.slice(0, 5);
        localStorage.setItem(key, JSON.stringify(list));
    } catch (e) {}

    if (window.location.hash === '#community') {
        switchDetailTab('community');
    }
});

function switchDetailTab(tabName) {
    document.querySelectorAll('.detail-tab-btn').forEach(b => b.classList.remove('active'));
    document.querySelectorAll('.detail-tab-pane').forEach(p => p.classList.remove('active'));

    const btn = document.getElementById('dtab-btn-' + tabName);
    const pane = document.getElementById('dtab-pane-' + tabName);
    if (btn && pane) {
        btn.classList.add('active');
        pane.classList.add('active');
    }
}

function setDetailQty(qty) {
    selectedQty = Math.max(1, qty);
    document.getElementById('detailQtyText').textContent = selectedQty;

    document.querySelectorAll('.reward-option-card').forEach(c => c.classList.remove('selected'));
    const matchCard = document.getElementById('qty-card-' + selectedQty);
    if (matchCard) matchCard.classList.add('selected');

    updateTotalPriceDisplay();
}

function changeDetailQty(delta) {
    setDetailQty(selectedQty + delta);
}

function updateTotalPriceDisplay() {
    const discount = Math.max(0, (selectedQty - 1) * 1000);
    const total = Math.max(0, (BASE_UNIT_PRICE * selectedQty) - discount);
    const rewardTitle = discount > 0
        ? '본품 ' + selectedQty + '개 (' + discount.toLocaleString() + '원 할인)'
        : '본품 1개 (기본가)';

    document.getElementById('detailTotalPriceText').textContent = total.toLocaleString() + '원';
    document.getElementById('detailDiscountInfo').textContent = discount > 0
        ? '🎉 다구매 혜택 ' + discount.toLocaleString() + '원 할인 적용됨'
        : '';

    document.getElementById('formRewardName').value = rewardTitle;
    document.getElementById('formRewardName2').value = rewardTitle;
    document.getElementById('formUnitPrice').value = total;
    document.getElementById('formUnitPrice2').value = total;
    document.getElementById('formQuantity').value = selectedQty;
    document.getElementById('formTotalAmount').value = total;
    document.getElementById('formTotalAmount2').value = total;

    document.getElementById('cartRewardName').value = rewardTitle;
    document.getElementById('cartRewardName2').value = rewardTitle;
    document.getElementById('cartUnitPrice').value = total;
    document.getElementById('cartUnitPrice2').value = total;
    document.getElementById('cartQuantity').value = selectedQty;
}

function prepareReportSubmit() {
    const reason = document.getElementById('reportReasonSelect').value;
    document.getElementById('reportFinalTitle').value = '[프로젝트 신고 #' + PRODUCT_ID + '] ' + reason;
    return confirm('이 프로젝트를 관리자에게 신고 접수하시겠습니까?');
}

function openMakerInquiryModal() {
    document.getElementById('makerInquiryModal').classList.add('active');
}

function closeMakerInquiryModal() {
    document.getElementById('makerInquiryModal').classList.remove('active');
}

function prepareInquiryText() {
    const type = document.getElementById('inqTypeSelect').value;
    const raw = document.getElementById('inqRawText').value.trim();
    document.getElementById('finalInquiryContent').value = '[문의/' + type + '] ' + raw;
}

function toggleDetailWish(event, btn, productId) {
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
    .then(data => console.log('상세페이지 찜 DB 동기화 성공:', data))
    .catch(error => console.error('상세페이지 찜 DB 동기화 에러:', error));
}