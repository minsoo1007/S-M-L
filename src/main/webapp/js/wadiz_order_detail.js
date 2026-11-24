function openReceiptModal() {
    document.getElementById('receiptPrintModal').classList.add('active');
}
function closeReceiptModal() {
    document.getElementById('receiptPrintModal').classList.remove('active');
}
function closeTrackingModal() {
    document.getElementById('deliveryTrackingModal').classList.remove('active');
}

// Preserve the receipt, delivery, refund, and print actions.
document.querySelectorAll('[data-order-detail-action]').forEach(el => {
    el.addEventListener('click', event => {
        const target = event.currentTarget;
        switch (target.dataset.orderDetailAction) {
            case 'receipt-open': openReceiptModal(); break;
            case 'receipt-close': closeReceiptModal(); break;
            case 'tracking-open':
                if (target.tagName === 'A') event.preventDefault();
                openTrackingModal(target.dataset.orderId);
                break;
            case 'tracking-close': closeTrackingModal(); break;
            case 'refund-open': document.getElementById('refundRequestDialog').showModal(); break;
            case 'dialog-close': target.closest('dialog').close(); break;
            case 'print': window.print(); break;
        }
    });
});
