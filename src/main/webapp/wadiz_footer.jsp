<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.text.NumberFormat, wadiz.product.dao.ProductDAO, wadiz.product.dto.ProductDTO" %>
<%
    String chatUserName = (String) session.getAttribute("user_name");
    if (chatUserName == null || chatUserName.trim().isEmpty()) {
        chatUserName = "서포터";
    }

    // 현재 접속한 페이지가 '메인 페이지' 또는 '고객센터(문의 게시판)'인지 판별
    String reqUri = request.getRequestURI() != null ? request.getRequestURI().toLowerCase() : "";
    String forwardUri = (String) request.getAttribute("javax.servlet.forward.request_uri");
    if (forwardUri == null) forwardUri = "";
    forwardUri = forwardUri.toLowerCase();

    boolean showChatbot = reqUri.contains("main") || reqUri.contains("support")
                       || forwardUri.contains("main") || forwardUri.contains("support")
                       || reqUri.endsWith("/webproject/");

    // 메인 또는 게시판 페이지일 때만 DB 카탈로그 조회 (백업 응답용)
    StringBuilder dbCatalogContext = new StringBuilder();
    if (showChatbot) {
        try {
            ProductDAO chatDao = new ProductDAO();
            List<ProductDTO> topProducts = chatDao.getProductList("ALL", "", "rate");
            NumberFormat chatNf = NumberFormat.getInstance();
            int limit = Math.min(15, topProducts.size());
            for (int i = 0; i < limit; i++) {
                ProductDTO item = topProducts.get(i);
                String safeTitle = item.getTitle() != null ? item.getTitle().replace("\"", "'").replace("\n", " ").replace("\r", "") : "";
                String safeCat = item.getCategory() != null ? item.getCategory().replace("\"", "'") : "";
                String safeMaker = item.getMaker() != null ? item.getMaker().replace("\"", "'") : "";
                dbCatalogContext.append(String.format(
                    "- [ID:%d] 제목: %s | 카테고리: %s | 메이커: %s | 달성률: %d%% | 누적펀딩액: %s원 | 남은기간: %d일\\n",
                    item.getId(), safeTitle, safeCat, safeMaker, item.getAchievementRate(), chatNf.format(item.getTotalAmount()), item.getRemainingDay()
                ));
            }
        } catch (Exception ignored) {}
    }
%>
<footer class="sml-common-footer no-print">
    <div class="footer-inner">
        <div class="footer-top-nav">
            <div class="f-nav-left">
    		<a href="javascript:void(0)" onclick="openTermsModal('회원가입약관', 'terms_join.png')">회원가입약관</a>
    		<a href="javascript:void(0)" onclick="openTermsModal('서비스이용약관', 'terms_service.png')">서비스이용약관</a>
    		<a href="javascript:void(0)" style="font-weight:800; color:#212529;" onclick="openTermsModal('개인정보처리방침', 'terms_privacy.png')">개인정보처리방침</a>
    		<a href="javascript:void(0)" onclick="openTermsModal('운영정책', 'terms_policy.png')">운영정책</a>
    		<a href="Maker.wa" style="color:#00c4c4; font-weight:700;">제휴·메이커 입점문의</a>
</div>
            <div class="f-nav-right">
                <a href="Main.wa">홈으로</a>
                <a href="Support.wa" style="color:#00c4c4; font-weight:800;">🎧 고객센터(FAQ·문의)</a>
                <a href="Wish.wa">찜 목록</a>
                <a href="Cart.wa">장바구니</a>
                <a href="MyPage.wa">마이페이지</a>
            </div>
        </div>

        <div class="footer-content">
            <div class="footer-cs-box">
                <div style="font-size:15px; font-weight:900; color:#212529; margin-bottom:6px;">
                    🎧 S-M-L 고객센터
                </div>
                <div style="font-size:22px; font-weight:900; color:#00c4c4; margin-bottom:6px;">
                    1661-9056
                </div>
                <div style="font-size:12.5px; color:#868e96; line-height:1.6;">
                    상담 가능 시간: 평일 09:00 ~ 18:00 (주말·공휴일 휴무)<br>
                    점심 시간: 12:00 ~ 13:00<br>
                    이메일 문의: <strong style="color:#495057;">help@sml-funding.kr</strong>
                </div>
            </div>

            <div class="footer-company-box">
                <div style="font-size:14px; font-weight:800; color:#212529; margin-bottom:8px;">
                    S-M-L(주) | 크라우드펀딩 & 프리오더 플랫폼
                </div>
                <p style="font-size:12.5px; color:#868e96; line-height:1.7;">
                    대표이사: 김재민 &nbsp;|&nbsp; 사업자등록번호: 258-87-01370 &nbsp;|&nbsp; 통신판매업신고번호: 2026-경기수원-0912호<br>
                    주소: 경기도 수원시 영통구 월드컵로 (S-M-L 디지털 캠퍼스) &nbsp;|&nbsp; 대표번호: 1661-9056<br>
                    <span style="display:inline-block; margin-top:6px; color:#adb5bd;">
                        ※ 일부 상품의 경우 S-M-L은 통신판매중개자이며 통신판매 당사자가 아닙니다. 해당되는 상품의 경우 상품, 상품정보, 거래에 관한 의무와 책임은 판매자(메이커)에게 있으므로, 각 상품 페이지에서 구체적인 내용을 확인하시기 바랍니다.
                    </span>
                </p>
                <div style="margin-top:12px; font-size:12px; font-weight:700; color:#adb5bd;">
                    © S-M-L Corp. All rights reserved.
                </div>
            </div>
        </div>
    </div>
</footer>

<style>
.sml-terms-backdrop {
    display: none;
    position: fixed;
    inset: 0;
    background: rgba(0, 0, 0, 0.65);
    z-index: 100000;
    justify-content: center;
    align-items: center;
    padding: 20px;
}
.sml-terms-backdrop.active {
    display: flex;
}
.sml-terms-modal {
    background: #fff;
    border-radius: 16px;
    width: 100%;
    max-width: 560px;
    max-height: 90vh;
    display: flex;
    flex-direction: column;
    overflow: hidden;
    box-shadow: 0 20px 50px rgba(0, 0, 0, 0.3);
}
.sml-terms-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding: 14px 20px;
    border-bottom: 1px solid #e9ecef;
    background: #f8f9fa;
}
.sml-terms-header h4 {
    margin: 0;
    font-size: 16px;
    font-weight: 800;
    color: #212529;
}
.sml-terms-close {
    background: none;
    border: none;
    font-size: 24px;
    line-height: 1;
    color: #868e96;
    cursor: pointer;
    padding: 0 4px;
}
.sml-terms-close:hover {
    color: #212529;
}
.sml-terms-body {
    padding: 16px;
    overflow-y: auto;
    text-align: center;
    background: #f1f3f5;
}
.sml-terms-body img {
    width: 100%;
    height: auto;
    border-radius: 8px;
    box-shadow: 0 4px 14px rgba(0, 0, 0, 0.1);
    display: block;
}
.sml-terms-footer {
    padding: 12px 20px;
    border-top: 1px solid #e9ecef;
    text-align: right;
    background: #fff;
}
.sml-terms-confirm {
    background: #00c4c4;
    color: #fff;
    border: none;
    border-radius: 8px;
    padding: 8px 20px;
    font-size: 13.5px;
    font-weight: 800;
    cursor: pointer;
}
.sml-terms-confirm:hover {
    background: #00a8a8;
}

/* =========================================================
   전 기기 호환 반응형 (폴더블 · 모바일 · 태블릿 · 스마트 디스플레이)
   ========================================================= */
html, body {
    max-width: 100vw !important;
    overflow-x: hidden !important;
}

/* 1. 태블릿 & 폴더블 펼침 (1024px 이하: iPad Mini, Surface Pro, Z Fold 펼침) */
@media (max-width: 1024px) {
    .sml-common-footer {
        padding: 28px 20px 36px !important;
    }

    /* 푸터 2단 그리드 → 1단 세로 배치로 강제 전환 */
    .sml-common-footer .footer-content {
        display: flex !important;
        flex-direction: column !important;
        gap: 20px !important;
    }

    .sml-common-footer .footer-cs-box,
    .sml-common-footer .footer-company-box {
        width: 100% !important;
        max-width: 100% !important;
        min-width: 0 !important;
        word-break: keep-all !important;
        overflow-wrap: break-word !important;
    }

    /* 챗봇 창이 화면보다 커지지 않도록 방어 */
    .sml-chatbot-window {
        max-width: calc(100vw - 32px) !important;
        max-height: calc(100dvh - 120px) !important;
    }
}

/* 2. 모바일 & 폴더블 접힘 (768px 이하: iPhone SE, Galaxy A55, Z Fold 접힘) */
@media (max-width: 768px) {
    /* 상단 헤더가 3~4줄로 쌓여 화면을 가리는 현상 방지 */
    header {
        position: relative !important;
    }

    .sml-common-footer .footer-top-nav {
        flex-direction: column !important;
        align-items: flex-start !important;
        gap: 10px !important;
    }

    .sml-common-footer .f-nav-left,
    .sml-common-footer .f-nav-right {
        gap: 10px 14px !important;
        font-size: 12px !important;
    }

    /* 챗봇 창: 344px~430px 전 기기 화면 폭에 자동 맞춤 */
    .sml-chatbot-window {
        left: 10px !important;
        right: 10px !important;
        bottom: 78px !important;
        width: auto !important;
        height: 70dvh !important;
        border-radius: 16px !important;
    }

    .sml-chatbot-fab {
        bottom: 16px !important;
        right: 16px !important;
        width: 52px !important;
        height: 52px !important;
        font-size: 22px !important;
    }

    .chat-quick-chips {
        flex-wrap: nowrap !important;
        overflow-x: auto !important;
        -webkit-overflow-scrolling: touch;
    }

    .chat-chip-btn {
        flex-shrink: 0 !important;
        white-space: nowrap !important;
    }

    .chat-input-area input {
        min-width: 0 !important;
    }
}
</style>

<div id="smlTermsBackdrop" class="sml-terms-backdrop no-print" onclick="if(event.target === this) closeTermsModal()">
    <div class="sml-terms-modal">
        <div class="sml-terms-header">
            <h4 id="smlTermsTitle">약관 안내</h4>
            <button type="button" class="sml-terms-close" onclick="closeTermsModal()" aria-label="닫기">&times;</button>
        </div>
        <div class="sml-terms-body">
            <img id="smlTermsImg" src="" alt="정관 이미지">
        </div>
        <div class="sml-terms-footer">
            <button type="button" class="sml-terms-confirm" onclick="closeTermsModal()">확인</button>
        </div>
    </div>
</div>

<script>
function openTermsModal(title, fileName) {
    var backdrop = document.getElementById('smlTermsBackdrop');
    document.getElementById('smlTermsTitle').textContent = 'S-M-L ' + title;
    document.getElementById('smlTermsImg').src = '<%= request.getContextPath() %>/images/' + fileName;
    backdrop.classList.add('active');
    document.body.style.overflow = 'hidden';
}

function closeTermsModal() {
    var backdrop = document.getElementById('smlTermsBackdrop');
    backdrop.classList.remove('active');
    document.body.style.overflow = '';
}

document.addEventListener('keydown', function(e) {
    if (e.key === 'Escape') closeTermsModal();
});
</script>

<% if (showChatbot) { %>
<!-- CSS 캐시와 무관하게 100% 정상 출력되도록 챗봇 전용 스타일 직접 내장 -->
<style>
.sml-chatbot-fab {
    position: fixed !important;
    bottom: 28px !important;
    right: 28px !important;
    width: 62px !important;
    height: 62px !important;
    border-radius: 50% !important;
    background: linear-gradient(135deg, #00c4c4 0%, #087f5b 100%) !important;
    color: #fff !important;
    border: none !important;
    box-shadow: 0 8px 24px rgba(0, 196, 196, 0.45) !important;
    cursor: pointer !important;
    z-index: 99999 !important;
    display: flex !important;
    justify-content: center !important;
    align-items: center !important;
    font-size: 26px !important;
    padding: 0 !important;
    margin: 0 !important;
    transition: transform 0.2s, box-shadow 0.2s !important;
}
.sml-chatbot-fab:hover {
    transform: translateY(-4px) scale(1.05) !important;
}
.sml-chatbot-badge {
    position: absolute !important;
    top: -2px !important;
    right: -2px !important;
    background: #fa5252 !important;
    color: #fff !important;
    font-size: 10px !important;
    font-weight: 900 !important;
    padding: 2px 6px !important;
    border-radius: 10px !important;
    border: 2px solid #fff !important;
    line-height: 1.2 !important;
}
.sml-chatbot-window {
    display: none !important;
    position: fixed !important;
    bottom: 102px !important;
    right: 28px !important;
    width: 580px !important;
    height: 657px !important;
    max-height: 78vh !important;
    background: #fff !important;
    border-radius: 20px !important;
    box-shadow: 0 16px 40px rgba(0, 0, 0, 0.18) !important;
    border: 1px solid #dee2e6 !important;
    z-index: 99999 !important;
    flex-direction: column !important;
    overflow: hidden !important;
    text-align: left !important;
}
.sml-chatbot-window.active {
    display: flex !important;
}
.chat-header {
    background: linear-gradient(135deg, #181a1b 0%, #0ca678 100%) !important;
    color: #fff !important;
    padding: 16px 18px !important;
    display: flex !important;
    justify-content: space-between !important;
    align-items: center !important;
}
.chat-messages-box {
    flex: 1 !important;
    padding: 16px !important;
    background: #f8f9fa !important;
    overflow-y: auto !important;
    display: flex !important;
    flex-direction: column !important;
    gap: 12px !important;
}
.chat-bubble-row {
    display: flex !important;
    gap: 8px !important;
    align-items: flex-start !important;
}
.chat-bubble-row.user {
    justify-content: flex-end !important;
}
.chat-bot-avatar {
    width: 32px !important;
    height: 32px !important;
    border-radius: 50% !important;
    background: #e6fcf5 !important;
    color: #0ca678 !important;
    display: flex !important;
    justify-content: center !important;
    align-items: center !important;
    font-size: 15px !important;
    flex-shrink: 0 !important;
    border: 1px solid #96f2d7 !important;
}
.chat-bubble {
    max-width: 90% !important;
    padding: 11px 14px !important;
    border-radius: 14px !important;
    font-size: 13px !important;
    line-height: 1.5 !important;
    word-break: keep-all !important;
}
.chat-bubble.bot {
    background: #fff !important;
    color: #212529 !important;
    border: 1px solid #e9ecef !important;
    border-top-left-radius: 4px !important;
    box-shadow: 0 2px 6px rgba(0,0,0,0.03) !important;
}
.chat-bubble.user {
    background: #00c4c4 !important;
    color: #fff !important;
    font-weight: 700 !important;
    border-top-right-radius: 4px !important;
}
.chat-quick-chips {
    display: flex !important;
    flex-wrap: wrap !important;
    gap: 6px !important;
    padding: 10px 14px !important;
    background: #fff !important;
    border-top: 1px solid #f1f3f5 !important;
}
.chat-chip-btn {
    width: auto !important;
    padding: 6px 11px !important;
    border-radius: 16px !important;
    background: #f1f3f5 !important;
    border: 1px solid #dee2e6 !important;
    color: #495057 !important;
    font-size: 11.5px !important;
    font-weight: 700 !important;
    cursor: pointer !important;
    margin: 0 !important;
}
.chat-chip-btn:hover {
    background: #e6fcf5 !important;
    color: #0ca678 !important;
    border-color: #00c4c4 !important;
}
.chat-input-area {
    display: flex !important;
    padding: 10px 12px !important;
    background: #fff !important;
    border-top: 1px solid #e9ecef !important;
    gap: 8px !important;
    align-items: center !important;
}
.chat-input-area input {
    flex: 1 !important;
    width: auto !important;
    border: 1px solid #dee2e6 !important;
    border-radius: 20px !important;
    padding: 9px 14px !important;
    font-size: 13px !important;
    outline: none !important;
    margin: 0 !important;
}
.chat-send-btn {
    width: auto !important;
    background: #212529 !important;
    color: #fff !important;
    border: none !important;
    border-radius: 20px !important;
    padding: 9px 16px !important;
    font-size: 12.5px !important;
    font-weight: 800 !important;
    cursor: pointer !important;
    margin: 0 !important;
}
.chat-send-btn:disabled {
    background: #adb5bd !important;
    cursor: not-allowed !important;
}

/* 모바일 환경(768px 이하) 챗봇 반응형 */
@media (max-width: 768px) {
    .sml-chatbot-fab {
        bottom: 18px !important;
        right: 18px !important;
        width: 54px !important;
        height: 54px !important;
        font-size: 22px !important;
    }

    .sml-chatbot-window {
        left: 12px !important;
        right: 12px !important;
        bottom: 82px !important;
        width: auto !important;
        height: 72vh !important;
        max-height: calc(100dvh - 100px) !important;
        border-radius: 16px !important;
    }

    .chat-header {
        padding: 13px 15px !important;
    }

    .chat-messages-box {
        padding: 12px !important;
    }

    .chat-quick-chips {
        flex-wrap: nowrap !important;
        overflow-x: auto !important;
        -webkit-overflow-scrolling: touch;
        padding: 8px 12px !important;
    }

    .chat-chip-btn {
        flex-shrink: 0 !important;
        white-space: nowrap !important;
    }

    .chat-input-area input {
        min-width: 0 !important;
        font-size: 13px !important;
    }
}
</style>

<!-- 우측 하단 플로팅 S-M-L Local AI 챗봇 버튼 -->
<button type="button" class="sml-chatbot-fab no-print" onclick="toggleSmlChatbot()" title="S-M-L AI 챗봇 상담">
    🤖
    <span class="sml-chatbot-badge">AI</span>
</button>

<div id="smlChatbotWindow" class="sml-chatbot-window no-print">
    <div class="chat-header">
        <div style="display:flex; align-items:center; gap:10px;">
            <div style="width:36px; height:36px; border-radius:50%; background:rgba(255,255,255,0.2); display:flex; justify-content:center; align-items:center; font-size:18px;">
                🤖
            </div>
            <div>
                <div style="font-size:14.5px; font-weight:900;">S-M-L Local AI AGENT</div>
                <div style="font-size:11px; color:#a3e635; font-weight:700;">● 재민 전용AI 응답 중</div>
            </div>
        </div>
        <button type="button" onclick="toggleSmlChatbot()" style="width:auto; background:none; border:none; color:#fff; font-size:22px; cursor:pointer; line-height:1; padding:0; margin:0;">&times;</button>
    </div>

    <div id="smlChatMessages" class="chat-messages-box">
        <div class="chat-bubble-row">
            <div class="chat-bot-avatar">🤖</div>
            <div class="chat-bubble bot">
                안녕하세요, <strong><%= chatUserName %></strong>님! 👋<br>
                S-M-L 실시간 DB와 연동된 <strong>재민's AI 챗봇</strong>입니다.<br><br>
                선물 추천, 인기 프로젝트 질문, 환불·배송 문의 등 무엇이든 자연스럽게 물어보세요!
            </div>
        </div>
    </div>

    <div class="chat-quick-chips">
        <button type="button" class="chat-chip-btn" onclick="sendQuickChat('특별한 선물용으로 좋은 프로젝트가 있을까?')">🎁 맞춤 선물 추천</button>
        <button type="button" class="chat-chip-btn" onclick="sendQuickChat('결제 취소나 환불은 어떻게 하는지 알려줘')">💳 취소/환불 방법</button>
        <button type="button" class="chat-chip-btn" onclick="sendQuickChat('내 주문 내역이랑 실시간 배송 조회는 어디서 봐?')">📦 주문/배송 조회</button>
        <button type="button" class="chat-chip-btn" onclick="sendQuickChat('메이커로 내 프로젝트를 오픈하려면 어떻게 해야 해?')">🛠️ 프로젝트 오픈</button>
    </div>

    <form class="chat-input-area" onsubmit="handleChatSubmit(event)">
        <input type="text" id="smlChatInput" placeholder="AI에게 무엇이든 물어보세요..." autocomplete="off">
        <button type="submit" id="smlChatSendBtn" class="chat-send-btn">전송</button>
    </form>
</div>

<script>
const SML_DB_CATALOG = "<%= dbCatalogContext.toString() %>";
const SML_USER_NAME = "<%= chatUserName.replace("\"", "\\\"") %>";

function toggleSmlChatbot() {
    const win = document.getElementById('smlChatbotWindow');
    if (win) {
        win.classList.toggle('active');
        if (win.classList.contains('active')) {
            setTimeout(() => document.getElementById('smlChatInput').focus(), 100);
        }
    }
}
let currentChatController = null; // 현재 진행 중인 스트리밍 취소용 컨트롤러

function handleChatSubmit(e) {
    e.preventDefault();

    // 이미 답변 생성 중일 때 '중지' 버튼을 누르면 즉시 취소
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

//답변 생성 중 입력창·퀵버튼 잠금 및 전송↔중지 버튼 전환 함수
function setChatGeneratingState(isGenerating) {
    const input = document.getElementById('smlChatInput');
    const sendBtn = document.getElementById('smlChatSendBtn');
    const chips = document.querySelectorAll('.chat-chip-btn');

    if (input) {
        input.disabled = isGenerating;
        input.placeholder = isGenerating ? "AI가 답변을 작성 중입니다..." : "AI에게 무엇이든 물어보세요...";
    }
    chips.forEach(btn => btn.disabled = isGenerating);

    if (sendBtn) {
        if (isGenerating) {
            sendBtn.textContent = "⏹ 중지";
            sendBtn.style.setProperty("background", "#e03131", "important");
        } else {
            sendBtn.textContent = "전송";
            sendBtn.style.setProperty("background", "#212529", "important");
        }
    }
}

async function sendQuickChat(userText) {
    // 이미 답변 생성 중이면 중복 요청 차단
    if (currentChatController) return;

    appendChatMessage(userText, 'user');

    currentChatController = new AbortController();
    setChatGeneratingState(true);

    // 글자가 실시간으로 채워질 빈 봇 말풍선 미리 생성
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

    let fullText = "";

    try {
        const response = await fetch("<%= request.getContextPath() %>/aiRecommend", {
            method: "POST",
            headers: { "Content-Type": "application/x-www-form-urlencoded; charset=UTF-8" },
            body: "query=" + encodeURIComponent(userText),
            signal: currentChatController.signal // 중지 버튼 클릭 시 요청 취소 연결
        });

        if (!response.ok) throw new Error("Servlet Error: " + response.status);

        const reader = response.body.getReader();
        const decoder = new TextDecoder("utf-8");
        let buffer = "";

        while (true) {
            const { done, value } = await reader.read();
            if (done) break;

            buffer += decoder.decode(value, { stream: true });
            const lines = buffer.split("\n");
            buffer = lines.pop();

            for (const line of lines) {
                if (!line.trim()) continue;
                try {
                    const json = JSON.parse(line);
                    if (json.message && json.message.content) {
                        fullText += json.message.content;
                        bubble.innerHTML = fullText
                            .replace(/\*\*(.*?)\*\*/g, '<strong>$1</strong>')
                            .replace(/\n/g, '<br>');
                        box.scrollTop = box.scrollHeight;
                    }
                } catch (e) {}
            }
        }
    } catch (err) {
        if (err.name === 'AbortError') {
            // 사용자가 '중지' 버튼을 눌러 취소한 경우
            bubble.innerHTML = (fullText
                ? fullText.replace(/\*\*(.*?)\*\*/g, '<strong>$1</strong>').replace(/\n/g, '<br>') + '<br>'
                : '')
                + '<span style="color:#e03131; font-size:11.5px; font-weight:700;">⏹ 답변 생성이 중단되었습니다.</span>';
        } else {
            console.error("스트리밍 실패, 기본 응답으로 전환:", err);
            bubble.innerHTML = generateFallbackReply(userText);
        }
    } finally {
        currentChatController = null;
        setChatGeneratingState(false);
        const input = document.getElementById('smlChatInput');
        if (input) input.focus();
    }
}

function appendLoadingBubble(id) {
    const box = document.getElementById('smlChatMessages');
    const row = document.createElement('div');
    row.className = 'chat-bubble-row';
    row.id = id;
    row.innerHTML = '<div class="chat-bot-avatar">🤖</div>'
                  + '<div class="chat-bubble bot" style="color:#868e96; font-weight:700;">AI가 DB를 분석해 답변을 작성 중입니다...</div>';
    box.appendChild(row);
    box.scrollTop = box.scrollHeight;
}

function removeLoadingBubble(id) {
    const el = document.getElementById(id);
    if (el) el.remove();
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
    const msg = q.toLowerCase();
    if (msg.includes('인기') || msg.includes('추천') || msg.includes('선물') || msg.includes('랭킹')) {
        const lines = SML_DB_CATALOG.split('\n').filter(l => l.trim().length > 0);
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
</script>
<% } %>
<script>
(function() {
    if (!document.querySelector('meta[name="viewport"]')) {
        var meta = document.createElement('meta');
        meta.name = 'viewport';
        meta.content = 'width=device-width, initial-scale=1.0';
        document.head.appendChild(meta);
    }
    if (!document.querySelector('link[href*="responsive.css"]')) {
        var link = document.createElement('link');
        link.rel = 'stylesheet';
        link.href = '<%= request.getContextPath() %>/css/responsive.css?v=4';
        document.head.appendChild(link);
    }
})();
</script>