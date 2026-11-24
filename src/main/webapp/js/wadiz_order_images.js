// Loaded before order images so even early network failures use the existing placeholder.
document.addEventListener('error', event => {
    const image = event.target;
    if (!(image instanceof HTMLImageElement)) return;
    const fallback = image.dataset.fallbackSrc;
    if (fallback && image.getAttribute('src') !== fallback) {
        image.src = fallback;
    }
}, true);
