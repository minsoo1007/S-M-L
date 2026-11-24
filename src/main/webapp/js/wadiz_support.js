const supportConfig = document.body.dataset;
const SUPPORT_GEMINI_KEY = supportConfig.supportApiKey;

window.addEventListener('DOMContentLoaded', () => {
    switchSupportTab(supportConfig.initialTab);
});

function switchSupportTab(tabName) {
    document.querySelectorAll('.mypage-tab-btn').forEach(btn => btn.classList.remove('active'));
    document.querySelectorAll('.mypage-tab-content').forEach(box => box.classList.remove('active'));

    const targetBtn = document.getElementById('sup-btn-' + tabName);
    const targetBox = document.getElementById('sup-tab-' + tabName);
    if (targetBtn && targetBox) {
        targetBtn.classList.add('active');
        targetBox.classList.add('active');
    }
}

function toggleFaq(qEl) {
    qEl.parentElement.classList.toggle('open');
}

function filterFaqCat(cat, btnEl) {
    document.querySelectorAll('.faq-pill-btn').forEach(b => b.classList.remove('active'));
    btnEl.classList.add('active');

    document.querySelectorAll('.faq-item').forEach(item => {
        const itemCat = item.getAttribute('data-cat');
        item.style.display = (cat === 'ALL' || itemCat === cat) ? 'block' : 'none';
    });
}

function toggleQnaCard(headerEl, canRead) {
    if (!canRead) {
        alert('🔒 비밀글입니다. 작성자 본인 또는 관리자만 열람할 수 있습니다.');
        return;
    }
    headerEl.parentElement.classList.toggle('open');
}

function openQnaWriteModal() {
    document.getElementById('qnaWriteModal').classList.add('active');
}

function closeQnaWriteModal() {
    document.getElementById('qnaWriteModal').classList.remove('active');
}

async function askSupportAi() {
    const q = document.getElementById('globalSupportSearch').value.trim();
    if (!q) {
        alert('질문할 내용을 입력해 주세요!');
        return;
    }

    const box = document.getElementById('aiSupportAnswerBox');
    const textEl = document.getElementById('aiSupportAnswerText');
    box.style.display = 'block';
    textEl.innerHTML = '<span class="support-ai-loading">🤖 AI가 답변을 작성 중입니다...</span>';

    let faqContext = "";
    const faqList = [];
    document.querySelectorAll('.faq-item').forEach(item => {
        const text = item.innerText.replace(/\s+/g, ' ').trim();
        faqContext += text + "\n";
        faqList.push(text);
    });

    const prompt = "너는 S-M-L 고객센터 AI 상담원이야. 아래 FAQ를 참고해서 고객 질문에 2~3문장으로 친절하게 답변해줘.\n\n"
                 + faqContext + "\n고객 질문: " + q;

    try {
        const res = await fetch(
            "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.8-flash:generateContent?key=" + SUPPORT_GEMINI_KEY.trim(),
            {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify({
                    contents: [{ parts: [{ text: prompt }] }]
                })
            }
        );
        const data = await res.json();

        if (data.candidates && data.candidates[0]) {
            let reply = data.candidates[0].content.parts[0].text;
            reply = reply.replace(/\*\*(.*?)\*\*/g, '<strong>$1</strong>').replace(/\n/g, '<br>');
            textEl.innerHTML = reply;
            return;
        }
    } catch (err) {
        // API 실패 시 아래 FAQ 자동 매칭으로 넘어감
    }

    // API 호출 실패 또는 무료 횟수 초과 시 FAQ에서 키워드 매칭 자동 답변
    const keywords = q.split(/\s+/).filter(w => w.length >= 2);
    const matched = faqList.find(text => keywords.some(k => text.includes(k)));
    if (matched) {
        textEl.innerHTML = '<strong>[FAQ 기반 빠른 안내]</strong><br>' + matched;
    } else {
        textEl.innerHTML = '현재 AI 응답이 지연되고 있습니다. 아래 <strong>자주 묻는 질문(FAQ)</strong>을 확인하시거나 <strong>1:1 문의</strong>를 남겨주시면 빠르게 도와드리겠습니다.';
    }
}

// Bind the page actions while retaining the existing tab/filter/modal behavior.
document.getElementById('globalSupportSearch').addEventListener('keydown', event => {
    if (event.key === 'Enter') askSupportAi();
});
document.querySelectorAll('[data-support-action]:not(form)').forEach(el => {
    el.addEventListener('click', event => {
        const target = event.currentTarget;
        switch (target.dataset.supportAction) {
            case 'ask': askSupportAi(); break;
            case 'ai-close': document.getElementById('aiSupportAnswerBox').style.display = 'none'; break;
            case 'tab': switchSupportTab(target.dataset.supportTab); break;
            case 'category': filterFaqCat(target.dataset.supportCategory, target); break;
            case 'faq-toggle': toggleFaq(target); break;
            case 'qna-toggle': toggleQnaCard(target, target.dataset.canRead === 'true'); break;
            case 'write-open': openQnaWriteModal(); break;
            case 'write-close': closeQnaWriteModal(); break;
        }
    });
});
document.querySelectorAll('form[data-support-action="delete"]').forEach(form => {
    form.addEventListener('submit', event => {
        if (!confirm('이 문의글을 삭제하시겠습니까?')) event.preventDefault();
    });
});
