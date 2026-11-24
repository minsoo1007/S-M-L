const smlFooterEl = document.getElementById('smlCommonFooter');
const SML_CONTEXT_PATH = smlFooterEl?.dataset.contextPath || '';

function openTermsModal(title, fileName) {
    const backdrop = document.getElementById('smlTermsBackdrop');
    document.getElementById('smlTermsTitle').textContent = 'S-M-L ' + title;
    document.getElementById('smlTermsImg').src = SML_CONTEXT_PATH + '/images/' + fileName;
    backdrop.classList.add('active');
    document.body.style.overflow = 'hidden';
}

function closeTermsModal() {
    const backdrop = document.getElementById('smlTermsBackdrop');
    if (backdrop) backdrop.classList.remove('active');
    document.body.style.overflow = '';
}

document.addEventListener('keydown', function (e) {
    if (e.key === 'Escape') closeTermsModal();
});

// 반응형 메타 태그 및 responsive.css 자동 보완
(function () {
    if (!document.querySelector('meta[name="viewport"]')) {
        const meta = document.createElement('meta');
        meta.name = 'viewport';
        meta.content = 'width=device-width, initial-scale=1.0';
        document.head.appendChild(meta);
    }
    if (!document.querySelector('link[href*="responsive.css"]')) {
        const link = document.createElement('link');
        link.rel = 'stylesheet';
        link.href = SML_CONTEXT_PATH + '/css/responsive.css?v=4';
        document.head.appendChild(link);
    }
})();

// =========================================================================
// S-M-L Local AI 챗봇 로직
// =========================================================================
let currentChatController = null;

function toggleSmlChatbot() {
    const win = document.getElementById('smlChatbotWindow');
    if (win) {
        win.classList.toggle('active');
        if (win.classList.contains('active')) {
            setTimeout(() => document.getElementById('smlChatInput')?.focus(), 100);
        }
    }
}

function handleChatSubmit(e) {
    e.preventDefault();
    if (currentChatController) {
        currentChatController.abort();
        return;
    }
    const input = document.getElementById('smlChatInput');
    const text = input.value.trim();
    if (!text) return;
    input.value = '';
    sendQuickChat(text);
}

function setChatGeneratingState(isGenerating) {
    const input = document.getElementById('smlChatInput');
    const sendBtn = document.getElementById('smlChatSendBtn');
    const chips = document.querySelectorAll('.chat-chip-btn');

    if (input) {
        input.disabled = isGenerating;
        input.placeholder = isGenerating ? 'AI가 답변을 작성 중입니다...' : 'AI에게 무엇이든 물어보세요...';
    }
    chips.forEach(btn => { btn.disabled = isGenerating; });

    if (sendBtn) {
        if (isGenerating) {
            sendBtn.textContent = '⏹ 중지';
            sendBtn.style.setProperty('background', '#e03131', 'important');
        } else {
            sendBtn.textContent = '전송';
            sendBtn.style.setProperty('background', '#212529', 'important');
        }
    }
}

async function sendQuickChat(userText) {
    if (currentChatController) return;

    appendChatMessage(userText, 'user');
    currentChatController = new AbortController();
    setChatGeneratingState(true);

    const box = document.getElementById('smlChatMessages');
    const row = document.createElement('div');
    row.className = 'chat-bubble-row';
    const bubble = document.createElement('div');
    bubble.className = 'chat-bubble bot';
    bubble.innerHTML = '<span style="color:#868e96; font-weight:700;">⏳ AI가 답변을 작성 중입니다...</span>';
    row.innerHTML = '<div class="chat-bot-avatar">🤖</div>';
    row.appendChild(bubble);
    box.appendChild(row);
    box.scrollTop = box.scrollHeight;

    let fullText = '';

    try {
        const response = await fetch(SML_CONTEXT_PATH + '/aiRecommend', {
            method: 'POST',
            headers: { 'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8' },
            body: 'query=' + encodeURIComponent(userText),
            signal: currentChatController.signal
        });

        if (!response.ok) throw new Error('Servlet Error: ' + response.status);

        const reader = response.body.getReader();
        const decoder = new TextDecoder('utf-8');
        let buffer = '';

        while (true) {
            const { done, value } = await reader.read();
            if (done) break;

            buffer += decoder.decode(value, { stream: true });
            const lines = buffer.split('\n');
            buffer = lines.pop();

            for (const line of lines) {
                if (!line.trim()) continue;
                try {
                    const json = JSON.parse(line);
                    if (json.message && json.message.content) {
                        fullText += json.message.content;
                        bubble.innerHTML = fullText
                            .replace(/\*\*(.*?)\*\*/g, '<strong>\$1</strong>')
                            .replace(/\n/g, '<br>');
                        box.scrollTop = box.scrollHeight;
                    }
                } catch (e) {}
            }
        }
    } catch (err) {
        if (err.name === 'AbortError') {
            bubble.innerHTML = (fullText
                ? fullText.replace(/\*\*(.*?)\*\*/g, '<strong>\$1</strong>').replace(/\n/g, '<br>') + '<br>'
                : '')
                + '<span style="color:#e03131; font-size:11.5px; font-weight:700;">⏹ 답변 생성이 중단되었습니다.</span>';
        } else {
            console.error('스트리밍 실패, 기본 응답으로 전환:', err);
            bubble.innerHTML = generateFallbackReply(userText);
        }
    } finally {
        currentChatController = null;
        setChatGeneratingState(false);
        const input = document.getElementById('smlChatInput');
        if (input) input.focus();
    }
}

function appendChatMessage(htmlText, sender) {
    const box = document.getElementById('smlChatMessages');
    const row = document.createElement('div');
    row.className = 'chat-bubble-row ' + (sender === 'user' ? 'user' : '');
    if (sender === 'bot') {
        row.innerHTML = '<div class="chat-bot-avatar">🤖</div><div class="chat-bubble bot">' + htmlText + '</div>';
    } else {
        row.innerHTML = '<div class="chat-bubble user">' + htmlText + '</div>';
    }
    box.appendChild(row);
    box.scrollTop = box.scrollHeight;
}

function generateFallbackReply(q) {
    const chatWin = document.getElementById('smlChatbotWindow');
    const catalog = chatWin?.dataset.catalog || '';
    const msg = q.toLowerCase();

    if (msg.includes('인기') || msg.includes('추천') || msg.includes('선물') || msg.includes('랭킹')) {
        const lines = catalog.split(/\\n|\n/).filter(l => l.trim().length > 0);
        let topHtml = '';
        for (let i = 0; i < Math.min(2, lines.length); i++) {
            const idMatch = lines[i].match(/\[ID:(\d+)\]/);
            const titleMatch = lines[i].match(/제목:\s*([^|]+)/);
            const rateMatch = lines[i].match(/달성률:\s*([^|]+)/);
            if (idMatch && titleMatch) {
                topHtml += '<div style="margin-top:8px; padding:8px 10px; background:#f8f9fa; border-radius:8px; border:1px solid #e9ecef;">'
                    + '<div style="font-weight:800; color:#212529; font-size:12.5px;">' + titleMatch[1].trim() + '</div>'
                    + '<div style="font-size:11.5px; color:#00c4c4; font-weight:800; margin:2px 0 6px;">달성률 ' + (rateMatch ? rateMatch[1].trim() : '') + '</div>'
                    + '<a href="Detail.wa?id=' + idMatch[1] + '" style="display:inline-block; background:#00c4c4; color:#fff; padding:4px 10px; border-radius:6px; text-decoration:none; font-weight:800; font-size:11px;">👉 이 프로젝트 보러가기</a>'
                    + '</div>';
            }
        }
        return '현재 S-M-L 데이터베이스 기준 <strong>가장 인기 있는 추천 프로젝트</strong>입니다! 🎯' + topHtml;
    }
    if (msg.includes('배송') || msg.includes('주문') || msg.includes('영수증')) {
        return '참여하신 펀딩의 <strong>실시간 배송 위치 조회</strong>와 <strong>전자 영수증(매출전표) 인쇄</strong>는 마이페이지 주문 상세에서 즉시 확인하실 수 있습니다! 🚚<br>'
            + '<a href="MyPage.wa?tab=orders" style="display:inline-block; margin-top:8px; background:#212529; color:#fff; padding:6px 12px; border-radius:8px; text-decoration:none; font-weight:800; font-size:12px;">📦 내 주문·배송 조회하기 →</a>';
    }
    if (msg.includes('환불') || msg.includes('취소') || msg.includes('결제')) {
        return 'S-M-L은 <strong>100% 안심 펀딩 보증제</strong>를 운영합니다! 🛡️<br>프로젝트 마감 전이라면 마이페이지에서 언제든 즉시 전액 결제 취소가 가능합니다.<br>'
            + '<a href="MyPage.wa?tab=orders" style="display:inline-block; margin-top:8px; background:#e03131; color:#fff; padding:6px 12px; border-radius:8px; text-decoration:none; font-weight:800; font-size:12px;">💳 결제 취소/환불 바로가기 →</a>';
    }
    if (msg.includes('메이커') || msg.includes('오픈') || msg.includes('등록')) {
        return '<strong>메이커 스튜디오</strong>에서 실시간 스토어 카드 미리보기와 정산 시뮬레이터를 체험하고 프로젝트를 오픈해 보세요! 🛠️<br>'
            + '<a href="Maker.wa" style="display:inline-block; margin-top:8px; background:#0ca678; color:#fff; padding:6px 12px; border-radius:8px; text-decoration:none; font-weight:800; font-size:12px;">🛠️ 메이커 스튜디오 이동 →</a>';
    }
    return '입력해주신 <strong>"' + q + '"</strong> 관련 프로젝트를 스토어에서 바로 찾아드릴까요? 🔍<br>'
        + '<a href="Main.wa?keyword=' + encodeURIComponent(q) + '" style="display:inline-block; margin-top:8px; background:#00c4c4; color:#fff; padding:6px 12px; border-radius:8px; text-decoration:none; font-weight:800; font-size:12px;">🔎 "' + q + '" 검색 결과 보기 →</a>';
}