document.querySelectorAll('[data-order-result-action="back"]').forEach(el => {
    el.addEventListener('click', event => {
        event.preventDefault();
        history.back();
    });
});
