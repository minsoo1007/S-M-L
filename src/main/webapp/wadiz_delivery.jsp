<%@ page pageEncoding="UTF-8" %>
let deliveryLoading = false;
async function openTrackingModal() {
    const panel = document.getElementById('deliveryTrackingModal');
    panel.classList.add('active');
    if (deliveryLoading) return;
    deliveryLoading = true;
    const number = panel.querySelector('[data-number]');
    const status = panel.querySelector('[data-status]');
    const list = panel.querySelector('.tracking-log-list');
    const steps = [...panel.querySelector('.tracking-step-bar').children];
    function setStep(index) {
        steps.forEach((step, i) => {
            step.classList.add('tracking-step-item');
            step.classList.toggle('done', index >= 0 && i < index);
            step.classList.toggle('current', i === index);
            const label = step.querySelector('.tracking-step-circle + div');
            if (label) label.style.color = i === index ? '#00c4c4' : i < index ? '#212529' : '#868e96';
        });
    }
    number.textContent = '';
    status.textContent = '';
    setStep(-1);
    list.textContent = '배송 정보를 조회하고 있습니다.';
    try {
        const response = await fetch('DeliveryTrack.wa?order_id=<%= orderId %>', {cache:'no-store'});
        if (!response.ok) throw new Error();
        const result = await response.json();
        number.textContent = [result.carrier, result.number].filter(Boolean).join(' ');
        const detailNumber = document.getElementById('detailTrackingNumber');
        if (detailNumber && result.number) detailNumber.textContent = number.textContent;
        const track = result.tracking ? JSON.parse(result.tracking).data?.track : null;
        status.textContent = track?.lastEvent?.status?.name || '';
        setStep(['AT_PICKUP','IN_TRANSIT','OUT_FOR_DELIVERY','DELIVERED'].indexOf(track?.lastEvent?.status?.code));
        list.textContent = track ? '등록된 배송 이력이 없습니다.' : result.message;
        const events = track?.events?.edges || [];
        if (events.length) list.replaceChildren();
        for (const edge of events.slice().reverse()) {
            const row = document.createElement('div');
            row.className = 'tracking-log-item';
            const event = edge.node;
            row.textContent = [event.time, event.status?.name, event.description].filter(Boolean).join(' · ');
            list.appendChild(row);
        }
    } catch (error) {
        list.textContent = '배송 정보를 조회할 수 없습니다.';
    } finally {
        deliveryLoading = false;
    }
}
