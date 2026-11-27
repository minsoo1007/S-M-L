<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.text.NumberFormat, wadiz.product.dao.ProductDAO, wadiz.product.dto.ProductDTO" %>
<%
    String chatUserName = (String) session.getAttribute("user_name");
    if (chatUserName == null || chatUserName.trim().isEmpty()) {
        chatUserName = "서포터";
    }

    String reqUri = request.getRequestURI() != null ? request.getRequestURI().toLowerCase() : "";
    String forwardUri = (String) request.getAttribute("javax.servlet.forward.request_uri");
    if (forwardUri == null) forwardUri = "";
    forwardUri = forwardUri.toLowerCase();

    boolean showChatbot = reqUri.contains("main") || reqUri.contains("support")
                       || forwardUri.contains("main") || forwardUri.contains("support")
                       || reqUri.endsWith("/webproject/");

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

    String escapedCatalog = dbCatalogContext.toString()
        .replace("&", "&amp;").replace("\"", "&quot;").replace("<", "&lt;").replace(">", "&gt;");
%>
<link rel="stylesheet" href="<%= request.getContextPath() %>/css/wadiz_footer.css?v=3">

<footer id="smlCommonFooter" class="sml-common-footer no-print"
        data-context-path="<%= request.getContextPath() %>">
    <div class="footer-inner">
        <div class="footer-top-nav">
            <div class="f-nav-left">
                <a href="javascript:void(0)" onclick="openTermsModal('회원가입약관', 'terms_join.png')">회원가입약관</a>
                <a href="javascript:void(0)" onclick="openTermsModal('서비스이용약관', 'terms_service.png')">서비스이용약관</a>
                <a href="javascript:void(0)" class="footer-link-privacy" onclick="openTermsModal('개인정보처리방침', 'terms_privacy.png')">개인정보처리방침</a>
                <a href="javascript:void(0)" onclick="openTermsModal('운영정책', 'terms_policy.png')">운영정책</a>
                <a href="Maker.wa" class="footer-link-accent">제휴·메이커 입점문의</a>
            </div>
            <div class="f-nav-right">
                <a href="Main.wa">홈으로</a>
                <a href="Support.wa" class="footer-link-support">🎧 고객센터(FAQ·문의)</a>
                <a href="Wish.wa">찜 목록</a>
                <a href="Cart.wa">장바구니</a>
                <a href="MyPage.wa">마이페이지</a>
            </div>
        </div>

        <div class="footer-content">
            <div class="footer-cs-box">
                <div class="footer-cs-title">🎧 S-M-L 고객센터</div>
                <div class="footer-cs-tel">1661-9056</div>
                <div class="footer-cs-hours">
                    상담 가능 시간: 평일 09:00 ~ 18:00 (주말·공휴일 휴무)<br>
                    점심 시간: 12:00 ~ 13:00<br>
                    이메일 문의: <strong>help@sml-funding.kr</strong>
                </div>
            </div>

            <div class="footer-company-box">
                <div class="footer-company-title">S-M-L(주) | 크라우드펀딩 플랫폼</div>
                <p class="footer-company-desc">
                    대표이사: 김재민 &nbsp;|&nbsp; 사업자등록번호: 258-87-01370 &nbsp;|&nbsp; 통신판매업신고번호: 2026-경기수원-0912호<br>
                    주소: 경기도 수원시 영통구 월드컵로 (S-M-L 디지털 캠퍼스)<span class="footer-pipe-mo"> | </span><span class="footer-tel-line">대표번호: 1661-9056</span>
                    <span class="footer-company-notice">
                        ※ 일부 상품의 경우 S-M-L은 통신판매중개자이며 통신판매 당사자가 아닙니다. 해당되는 상품의 경우 상품, 상품정보, 거래에 관한 의무와 책임은 판매자(메이커)에게 있으므로, 각 상품 페이지에서 구체적인 내용을 확인하시기 바랍니다.
                    </span>
                </p>
                <div class="footer-copyright">© S-M-L Corp. All rights reserved.</div>
            </div>
        </div>
    </div>
</footer>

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

<% if (showChatbot) { %>
<div class="sml-bot-dock no-print">
    <button type="button" id="btnMotionToggle" class="sml-motion-btn" onclick="toggleBotMotion()" title="카메라 모션 따라하기">
        📷 모션 OFF
    </button>

    <button type="button" class="sml-chatbot-fab sml-shop-bot" onclick="toggleSmlChatbot()" title="S-M-L AI 챗봇 상담">
        <svg id="smlBotSvg" viewBox="0 0 100 100" width="56" height="56" aria-hidden="true">
            <!-- 몸통 -->
            <g id="bot-body">
                <rect x="28" y="48" width="38" height="30" rx="10" fill="#00c4c4"/>
                <rect x="36" y="76" width="8" height="10" rx="4" fill="#212529"/>
                <rect x="50" y="76" width="8" height="10" rx="4" fill="#212529"/>
            </g>
            <!-- 머리 (고개 기울기 모션) -->
            <g id="bot-head" style="transform-origin: 47px 44px;">
			    <line x1="47" y1="8" x2="47" y2="16" stroke="#212529" stroke-width="3" stroke-linecap="round"/>
			    <circle id="bot-antenna" cx="47" cy="7" r="3.5" fill="#00f0ff"/>
			    <rect x="23" y="15" width="48" height="32" rx="12" fill="#212529"/>
			    <!-- 기본 눈 -->
			    <g class="bot-eyes-normal">
			        <circle cx="38" cy="30" r="4" fill="#00f0ff"/>
			        <circle cx="56" cy="30" r="4" fill="#00f0ff"/>
			    </g>
			    <!-- 웃는 눈 (^ ^) -->
			    <g class="bot-eyes-happy" style="display:none;">
			        <path d="M34 31 Q38 25 42 31" stroke="#00f0ff" stroke-width="2.8" fill="none" stroke-linecap="round"/>
			        <path d="M52 31 Q56 25 60 31" stroke="#00f0ff" stroke-width="2.8" fill="none" stroke-linecap="round"/>
		    </g>
    <!-- 입 (말할 때 오물오물) -->
    <path id="bot-mouth" d="M40 38 Q47 43 54 38" stroke="#ffffff" stroke-width="2.5" fill="none" stroke-linecap="round"/>
</g>
            <!-- 장바구니 든 팔 (흔들림 / 손들기 모션) -->
            <g id="bot-cart" style="transform-origin: 66px 56px;">
                <path d="M64 56 L72 60" stroke="#212529" stroke-width="4" stroke-linecap="round"/>
                <path d="M70 58 Q77 45 84 58" fill="none" stroke="#212529" stroke-width="2.5" stroke-linecap="round"/>
                <path d="M68 58 L87 58 L83 77 L72 77 Z" fill="#ffd43b" stroke="#212529" stroke-width="2" stroke-linejoin="round"/>
                <line x1="74" y1="63" x2="75" y2="73" stroke="#e67700" stroke-width="1.8" stroke-linecap="round"/>
                <line x1="81" y1="63" x2="80" y2="73" stroke="#e67700" stroke-width="1.8" stroke-linecap="round"/>
            </g>
        </svg>
        <span class="sml-chatbot-badge">AI</span>
    </button>

    <video id="botMotionVideo" autoplay playsinline muted style="display:none;"></video>
</div>

<div id="smlChatbotWindow" class="sml-chatbot-window no-print"
     data-catalog="<%= escapedCatalog %>">
    <div class="chat-header">
        <div class="chat-header-profile">
            <div class="chat-header-avatar">🤖</div>
            <div>
                <div class="chat-header-title">S-M-L Local AI AGENT</div>
                <div class="chat-header-status">● 재민 전용AI 응답 중</div>
            </div>
        </div>
			<div style="display:flex; align-items:center; gap:8px;">
            	<button type="button" id="btnChatTts" class="chat-tts-btn" onclick="toggleChatTts()" title="음성 답변 켜기/끄기">🔊</button>
            	<button type="button" class="chat-header-close" onclick="toggleSmlChatbot()">&times;</button>
        	</div>        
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
        <button type="button" id="btnChatMic" class="chat-mic-btn" onclick="toggleVoiceInput()" title="음성으로 질문하기">🎙️</button>
        <input type="text" id="smlChatInput" placeholder="AI에게 무엇이든 물어보세요..." autocomplete="off">
        <button type="submit" id="smlChatSendBtn" class="chat-send-btn">전송</button>
    </form>
</div>
<% } %>
<script src="<%= request.getContextPath() %>/js/wadiz_footer.js?v=3"></script>
