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
<link rel="stylesheet" href="<%= request.getContextPath() %>/css/wadiz_footer.css?v=1">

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
                <div class="footer-company-title">S-M-L(주) | 크라우드펀딩 &amp; 프리오더 플랫폼</div>
                <p class="footer-company-desc">
                    대표이사: 김재민 &nbsp;|&nbsp; 사업자등록번호: 258-87-01370 &nbsp;|&nbsp; 통신판매업신고번호: 2026-경기수원-0912호<br>
                    주소: 경기도 수원시 영통구 월드컵로 (S-M-L 디지털 캠퍼스) &nbsp;|&nbsp; 대표번호: 1661-9056<br>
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
<button type="button" class="sml-chatbot-fab no-print" onclick="toggleSmlChatbot()" title="S-M-L AI 챗봇 상담">
    🤖
    <span class="sml-chatbot-badge">AI</span>
</button>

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
        <button type="button" class="chat-header-close" onclick="toggleSmlChatbot()">&times;</button>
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
<% } %>

<script src="<%= request.getContextPath() %>/js/wadiz_footer.js?v=1"></script>