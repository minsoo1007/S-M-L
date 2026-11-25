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
const CHAT_STORAGE_KEY = 'sml_chat_history_v1';

// 대화 내역 저장
function saveChatHistory() {
    const box = document.getElementById('smlChatMessages');
    if (box) {
        sessionStorage.setItem(CHAT_STORAGE_KEY, box.innerHTML);
    }
}

// 페이지 로드 시 이전 대화 내역 복원
document.addEventListener('DOMContentLoaded', function () {
    const box = document.getElementById('smlChatMessages');
    const saved = sessionStorage.getItem(CHAT_STORAGE_KEY);
    if (box && saved) {
        box.innerHTML = saved;
        box.scrollTop = box.scrollHeight;
    }
});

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

// [추가] AI 응답의 마크다운([상품명](Detail.wa?id=숫자), **강조**, 줄바꿈)을 HTML로 변환
function formatChatReply(text) {
    return text
        // 1) 정상적인 마크다운 링크: [상품명](Detail.wa?id=숫자)
        .replace(/\[([^\]]+)\]\s*\((Detail\.wa\?id=\d+)\)/g,
            '<a href="$2" style="color:#00b2b2; font-weight:800; text-decoration:underline; text-underline-offset:3px;">$1 🔗</a>')
        // 2) 괄호만 있는 링크: (Detail.wa?id=숫자)
        .replace(/\((Detail\.wa\?id=\d+)\)/g,
            '<a href="$1" style="color:#00b2b2; font-weight:800; text-decoration:underline; margin-left:4px;">[상품 보러가기 🔗]</a>')
        // 3) [추가] 괄호 없이 주소만 나온 경우: Detail.wa?id=숫자 → 버튼으로 변환 (ID 숨김)
        .replace(/(?<!href=")(Detail\.wa\?id=\d+)/g,
            '<a href="$1" style="color:#00b2b2; font-weight:800; text-decoration:underline; margin-left:4px;">[상품 보러가기 🔗]</a>')
        .replace(/\*\*(.*?)\*\*/g, '<strong>$1</strong>')
        .replace(/\n/g, '<br>');
}

async function sendQuickChat(userText) {
    if (currentChatController) return;

    appendChatMessage(userText, 'user');
    currentChatController = new AbortController();
    setChatGeneratingState(true);
		setBotExpression('thinking');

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
						bubble.innerHTML = formatChatReply(fullText);
                        box.scrollTop = box.scrollHeight;
                    }
                } catch (e) {}
            }
        }
    } catch (err) {
        if (err.name === 'AbortError') {
           bubble.innerHTML = (fullText ? formatChatReply(fullText) + '<br>' : '') 
                + '<span style="color:#e03131; font-size:11.5px; font-weight:700;">⏹ 답변 생성이 중단되었습니다.</span>';
        } else {
            console.error('스트리밍 실패, 기본 응답으로 전환:', err);
            bubble.innerHTML = generateFallbackReply(userText);
        }
    } finally {
		saveChatHistory();
        currentChatController = null;
        setChatGeneratingState(false);
        const input = document.getElementById('smlChatInput');
        if (input) input.focus();
		if (fullText) {
		    speakBotText(fullText);
		} else {
		    setBotExpression('idle');
		}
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
	saveChatHistory();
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

let motionStream = null;
let motionLoopId = null;

async function toggleBotMotion() {
    const btn = document.getElementById('btnMotionToggle');
    const fab = document.querySelector('.sml-shop-bot');
    const video = document.getElementById('botMotionVideo');
    const headEl = document.getElementById('bot-head');
    const cartEl = document.getElementById('bot-cart');
    const svgEl = document.getElementById('smlBotSvg');

    // 이미 켜져 있으면 끄고 우측 하단 원래 자리로 복귀
    if (motionStream) {
        motionStream.getTracks().forEach(t => t.stop());
        motionStream = null;
        cancelAnimationFrame(motionLoopId);
        fab.classList.remove('motion-active');
        btn.classList.remove('active');
        fab.style.transform = '';
        if (headEl) headEl.style.transform = '';
        if (cartEl) cartEl.style.transform = '';
        if (svgEl) svgEl.style.transform = '';
        btn.textContent = '📷 모션 OFF';
        return;
    }

    try {
        btn.textContent = '⏳ 로딩중...';
        btn.disabled = true;

        // 1. 웹캠 권한 요청
        motionStream = await navigator.mediaDevices.getUserMedia({ video: { width: 320, height: 240 } });
        video.srcObject = motionStream;
        await video.play();

        // 2. MediaPipe HandLandmarker 로드
        const vision = await import('https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@0.10.14/vision_bundle.mjs');
        const fileset = await vision.FilesetResolver.forVisionTasks(
            'https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@0.10.14/wasm'
        );
        const handLandmarker = await vision.HandLandmarker.createFromOptions(fileset, {
            baseOptions: {
                modelAssetPath: 'https://storage.googleapis.com/mediapipe-models/hand_landmarker/hand_landmarker/float16/1/hand_landmarker.task'
            },
            runningMode: 'VIDEO',
            numHands: 1
        });

        let curX = window.innerWidth - 120;
        let curY = window.innerHeight - 140;
        let wasPinching = false;     // 중복 클릭 방지용
        let lastClickTime = 0;       // 클릭 쿨타임 (0.6초)
        let prevFistY = null;        // 주먹 스크롤 기준 Y좌표

        fab.classList.add('motion-active');
        fab.style.transform = `translate3d(${curX}px, ${curY}px, 0)`;
        btn.classList.add('active');
        btn.textContent = '🖐️ 손 마우스 ON';
        btn.disabled = false;

        const dist = (a, b) => Math.hypot(a.x - b.x, a.y - b.y);

        // 캐릭터 중심 좌표 아래의 실제 버튼/링크를 클릭하는 헬퍼
        function triggerHandClick(x, y) {
            fab.style.pointerEvents = 'none'; // 캐릭터 자신이 클릭되지 않게 잠시 투과
            const target = document.elementFromPoint(x, y);
            fab.style.pointerEvents = '';

            if (target) {
                const clickable = target.closest('a, button, input, select, [onclick], .project-card') || target;
                clickable.click();
            }
        }

        // 3. 실시간 손 추적 → 이동 / 클릭 / 스크롤
        function track() {
            if (!motionStream) return;
            const res = handLandmarker.detectForVideo(video, performance.now());

            if (res.landmarks && res.landmarks[0]) {
                const lm = res.landmarks[0];

                // (1) 손바닥 중심(9번) 좌표로 캐릭터 이동
                const pad = 20;
                const maxW = window.innerWidth - 110;
                const maxH = window.innerHeight - 110;
                const targetX = Math.max(pad, Math.min(maxW, (1 - lm[9].x) * window.innerWidth - 48));
                const targetY = Math.max(pad, Math.min(maxH, lm[9].y * window.innerHeight - 48));

                curX += (targetX - curX) * 0.22;
                curY += (targetY - curY) * 0.22;
                fab.style.transform = `translate3d(${curX}px, ${curY}px, 0)`;

                // (2) 고개 기울기
                const dx = (1 - lm[9].x) - (1 - lm[0].x);
                const dy = lm[9].y - lm[0].y;
                const angleDeg = (Math.atan2(dy, dx) * 180 / Math.PI) + 90;
                headEl.style.transform = `rotate(${Math.max(-35, Math.min(35, angleDeg))}deg)`;

                // (3) 손가락 펴짐 개수 & 집기(👌) 감지
                const fingerTips = [8, 12, 16, 20];
                const fingerPips = [6, 10, 14, 18];
                let extendedCount = 0;
                for (let i = 0; i < 4; i++) {
                    if (dist(lm[0], lm[fingerTips[i]]) > dist(lm[0], lm[fingerPips[i]])) {
                        extendedCount++;
                    }
                }
                const isPinch = dist(lm[4], lm[8]) < 0.055;

                // (4) 제스처별 동작 실행
                if (extendedCount === 0) {
                    // ✊ 주먹 쥐고 위/아래 이동 → 페이지 스크롤
                    cartEl.style.transform = 'translateY(-16px) rotate(-25deg)';
                    svgEl.style.transform = 'scale(1.05)';
                    if (prevFistY !== null) {
                        const deltaY = (lm[9].y - prevFistY) * window.innerHeight * 2.5;
                        if (Math.abs(deltaY) > 4) {
                            window.scrollBy(0, deltaY);
                        }
                    }
                    prevFistY = lm[9].y;
                    wasPinching = false;
                } else {
                    prevFistY = null;

                    if (isPinch) {
                        // 👌 엄지+검지 집기 → 클릭!
                        cartEl.style.transform = 'translateY(-8px) rotate(-10deg)';
                        svgEl.style.transform = 'scale(1.22)';

                        const now = Date.now();
                        if (!wasPinching && now - lastClickTime > 600) {
                            wasPinching = true;
                            lastClickTime = now;
                            // 캐릭터 중심점(curX + 48, curY + 48) 아래 요소 클릭
                            triggerHandClick(curX + 48, curY + 48);
                        }
                    } else {
                        // 🖐️ 손바닥 펴기 → 일반 이동
                        cartEl.style.transform = 'translateY(0) rotate(0deg)';
                        svgEl.style.transform = 'scale(1)';
                        wasPinching = false;
                    }
                }
            }
            motionLoopId = requestAnimationFrame(track);
        }
        track();
    } catch (e) {
        if (motionStream) {
            motionStream.getTracks().forEach(t => t.stop());
            motionStream = null;
        }
        fab.classList.remove('motion-active');
        btn.classList.remove('active');
        fab.style.transform = '';
        if (svgEl) svgEl.style.transform = '';
        btn.textContent = '📷 모션 OFF';
        btn.disabled = false;
        alert('카메라 권한이 필요하거나 HTTPS/localhost 환경에서만 동작합니다.');
        console.error(e);
    }
}

// =========================================================================
// 캐릭터 표정 & 음성 대화 (STT / TTS)
// =========================================================================
let isTtsEnabled = true;
let speechRecognition = null;

function setBotExpression(mood) {
    const svg = document.getElementById('smlBotSvg');
    if (!svg) return;
    svg.classList.remove('mood-listening', 'mood-thinking', 'mood-speaking', 'mood-happy');
    if (mood && mood !== 'idle') {
        svg.classList.add('mood-' + mood);
    }
}

let currentBotAudio = null;

function toggleChatTts() {
    isTtsEnabled = !isTtsEnabled;
    const btn = document.getElementById('btnChatTts');
    if (btn) btn.textContent = isTtsEnabled ? '🔊' : '🔇';
    if (!isTtsEnabled) {
        if (currentBotAudio) {
            currentBotAudio.pause();
            currentBotAudio = null;
        }
        if (window.speechSynthesis) window.speechSynthesis.cancel();
        setBotExpression('idle');
    }
}

async function speakBotText(rawText) {
    if (!isTtsEnabled || !rawText) return;

    if (currentBotAudio) {
        currentBotAudio.pause();
        currentBotAudio = null;
    }

    // 링크 URL·마크다운·특수기호 제거 후 자연스럽게 읽기
	const cleanText = rawText
		.replace(/\[([^\]]+)\]\s*\([^)]+\)/g, '$1')
		.replace(/\(Detail\.wa\?id=\d+\)/g, '')
		.replace(/[*#_`~]/g, '')
		.replace(/\p{Extended_Pictographic}/gu, '')
		.replace(/[\uD800-\uDFFF]/g, '')
		.replace(/\n+/g, ' ')
		.replace(/\(?Detail\.wa\?id=\d+\)?/g, '')
		.trim();

    if (!cleanText) return;

    try {
        const res = await fetch(SML_CONTEXT_PATH + '/aiTts', {
            method: 'POST',
            headers: { 'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8' },
            body: 'text=' + encodeURIComponent(cleanText)
        });

        if (!res.ok) throw new Error('Fish Audio TTS Error: ' + res.status);

        const audioBlob = await res.blob();
        const audioUrl = URL.createObjectURL(audioBlob);
        currentBotAudio = new Audio(audioUrl);

        currentBotAudio.onplay = () => setBotExpression('speaking');
        currentBotAudio.onended = () => {
            URL.revokeObjectURL(audioUrl);
            currentBotAudio = null;
            setBotExpression('happy');
            setTimeout(() => setBotExpression('idle'), 2500);
        };
        currentBotAudio.onerror = () => {
            setBotExpression('idle');
        };

        await currentBotAudio.play();
    } catch (e) {
        console.warn('Fish Audio 실패, 기본 브라우저 TTS로 전환:', e);
        if (window.speechSynthesis) {
            const utter = new SpeechSynthesisUtterance(cleanText);
            utter.lang = 'ko-KR';
            utter.onstart = () => setBotExpression('speaking');
            utter.onend = () => {
                setBotExpression('happy');
                setTimeout(() => setBotExpression('idle'), 2500);
            };
            window.speechSynthesis.speak(utter);
        }
    }
}

function toggleVoiceInput() {
    const SpeechRec = window.SpeechRecognition || window.webkitSpeechRecognition;
    if (!SpeechRec) {
        alert('현재 브라우저는 음성 인식을 지원하지 않습니다. (Chrome 권장)');
        return;
    }

    const micBtn = document.getElementById('btnChatMic');
    if (speechRecognition) {
        speechRecognition.stop();
        return;
    }

    speechRecognition = new SpeechRec();
    speechRecognition.lang = 'ko-KR';
    speechRecognition.interimResults = false;

    speechRecognition.onstart = () => {
        if (micBtn) micBtn.classList.add('listening');
        setBotExpression('listening');
        const input = document.getElementById('smlChatInput');
        if (input) input.placeholder = '🎙️ 말씀해 주세요...';
    };

    speechRecognition.onresult = (e) => {
        const transcript = e.results[0][0].transcript.trim();
        if (transcript) {
            sendQuickChat(transcript);
        }
    };

    speechRecognition.onend = () => {
        speechRecognition = null;
        if (micBtn) micBtn.classList.remove('listening');
        setBotExpression('idle');
        const input = document.getElementById('smlChatInput');
        if (input && !input.disabled) input.placeholder = 'AI에게 무엇이든 물어보세요...';
    };

    speechRecognition.onerror = () => {
        speechRecognition = null;
        if (micBtn) micBtn.classList.remove('listening');
        setBotExpression('idle');
    };

    speechRecognition.start();
}