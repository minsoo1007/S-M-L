document.querySelectorAll('.pay-view [data-payment-action]').forEach(el => {
    el.addEventListener('click', event => {
        const target = event.currentTarget;
        if (target.dataset.paymentAction === 'open') {
            document.getElementById(target.dataset.paymentDialog).showModal();
        } else if (target.dataset.paymentAction === 'close') {
            target.closest('dialog').close();
        }
    });
});
