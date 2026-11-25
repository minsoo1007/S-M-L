<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*" %>
<%
    request.setCharacterEncoding("UTF-8");

    List<String[]> qnaList = (List<String[]>) request.getAttribute("qnaList");
    if (qnaList == null) {
        response.sendRedirect("Support.wa");
        return;
    }

    String qnaCat = (String) request.getAttribute("qnaCat");
    String keyword = (String) request.getAttribute("keyword");
    boolean isAdmin = Boolean.TRUE.equals(request.getAttribute("isAdmin"));
    String currentUserId = (String) request.getAttribute("currentUserId");
    String currentUserName = (String) request.getAttribute("currentUserName");

    List<String[]> noticeList = (List<String[]>) request.getAttribute("noticeList");
    if (noticeList == null) noticeList = new ArrayList<String[]>();
    String targetNoticeId = request.getParameter("noticeId") != null ? request.getParameter("noticeId") : "";
    List<String[]> onlyNotices = new ArrayList<String[]>();
    List<String[]> onlyFaqs = new ArrayList<String[]>();
    for (String[] n : noticeList) {
        if ("FAQ".equalsIgnoreCase(n[1])) onlyFaqs.add(n);
        else onlyNotices.add(n);
    }
    String initialTab = request.getParameter("tab") != null ? request.getParameter("tab") : "faq";
    String written = request.getParameter("written");
    String answered = request.getParameter("answered");

    int waitingCount = 0;
    int answeredCount = 0;
    for (String[] q : qnaList) {
        if ("ANSWERED".equalsIgnoreCase(q[8])) answeredCount++;
        else waitingCount++;
    }
%>
<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>고객센터 (FAQ · 1:1 문의 게시판) - S-M-L</title>
    <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css" />
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/wadiz_style.css?v=10">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/support.css?v=1">
</head>
<body class="wadiz-support-page" data-initial-tab="<%= wadiz.order.payment.FundingWeb.html(initialTab) %>" data-support-api-key="REMOVED">

<header>
    <div class="inner support-header-width">
        <div class="support-header-title">
            <a href="Main.wa" class="logo">S-M-L 고객센터</a>
            <span class="support-header-badge">소비자 FAQ · 문의 게시판</span>
        </div>
        <div class="support-header-links">
            <a href="Wish.wa" class="btn-header">찜 목록 💖</a>
            <a href="Cart.wa" class="btn-header">장바구니 🛒</a>
            <a href="MyPage.wa" class="btn-header">마이페이지</a>
            <a href="Main.wa" class="support-back-link">← 메인 스토어로</a>
        </div>
    </div>
</header>

<!-- 상단 히어로 배너 & 통합 검색창 -->
<section class="support-hero">
    <div class="support-hero-inner">
        <span class="support-hero-badge">
            🎧 S-M-L HELP CENTER
        </span>
        <h1 class="support-hero-title">무엇을 도와드릴까요?</h1>
        <p class="support-hero-description">자주 묻는 질문(FAQ)을 빠르게 검색하거나 1:1 문의 게시판에 질문을 남겨주세요.</p>

        <div class="support-search-bar">
            <i class="fa-solid fa-magnifying-glass support-search-icon"></i>
            <input type="text" id="globalSupportSearch" placeholder="궁금한 내용을 입력하고 검색을 눌러보세요 (예: 환불은 언제 되나요?)">
            <button type="button" data-support-action="ask">✨ AI 검색</button>
        </div>

        <div id="aiSupportAnswerBox" class="support-ai-answer">
            <div class="support-ai-answer-heading">
                <strong class="support-ai-answer-title">🤖 S-M-L AI 자동 답변</strong>
                <button type="button" data-support-action="ai-close" class="support-ai-close">&times;</button>
            </div>
            <div id="aiSupportAnswerText" class="support-ai-answer-text"></div>
        </div>
    </div>
</section>

<div class="container support-content-width">
    <% if ("1".equals(written)) { %>
        <div class="alert-toast support-alert">✅ 문의글이 성공적으로 등록되었습니다! 담당자가 확인 후 빠르게 답변드리겠습니다.</div>
    <% } %>
    <% if ("1".equals(answered)) { %>
        <div class="alert-toast support-alert">✅ 관리자 공식 답변이 정상적으로 등록되었습니다!</div>
    <% } %>

    <div class="support-layout-grid">
        
        <!-- ===============================================================
             왼쪽 메인 영역: 탭 1 (소비자 FAQ) & 탭 2 (1:1 문의 게시판)
             =============================================================== -->
        <div>
            <!-- 탭 스위치 -->
            <div class="support-qna-heading">
                <div class="mypage-tabs support-qna-tabs">
                	<button type="button" class="mypage-tab-btn" id="sup-btn-notice" style="outline:none;" data-support-action="tab" data-support-tab="notice">
                        📢 공지사항 (<%= onlyNotices.size() %>)
                    </button>
                    <button type="button" class="mypage-tab-btn" id="sup-btn-faq" data-support-action="tab" data-support-tab="faq">
                        💡 FAQ 자주 묻는 질문 (<%= onlyFaqs.size() %>)
                    </button>
                    <button type="button" class="mypage-tab-btn" id="sup-btn-qna" data-support-action="tab" data-support-tab="qna">
                        📝 고객 문의 게시판 (<%= qnaList.size() %>)
                    </button>
                </div>

                <button type="button" data-support-action="write-open" class="support-write-button">
                    ✏️ 관리자 1:1 문의글 작성하기
                </button>
            </div>
            <!-- [탭 0] 관리자 등록 공지사항 · FAQ -->
            <div class="mypage-tab-content" id="sup-tab-notice">
                <% if (onlyNotices.isEmpty()) { %>
                    <div class="panel support-qna-empty">등록된 공지사항이 없습니다.</div>
                <% } else { for (String[] n : onlyNotices) {
                    boolean isTarget = targetNoticeId.equals(n[0]);
                    boolean isNotice = "NOTICE".equalsIgnoreCase(n[1]);
                    boolean isPinned = "1".equals(n[4]);
                %>
                    <div class="faq-item <%= isTarget ? "open" : "" %>" id="notice-item-<%= n[0] %>">
                        <div class="faq-question" data-support-action="faq-toggle">
                            <div>
                                <span class="faq-q-badge"><%= isNotice ? "공지" : "FAQ" %></span>
                                <% if (isPinned) { %><span class="faq-q-badge" style="background:#fff3bf; color:#e67700;">고정</span><% } %>
                                <%= wadiz.order.payment.FundingWeb.html(n[2]) %>
                            </div>
                            <div style="display:flex; align-items:center; gap:10px; font-size:12px; color:#868e96;">
                                <span><%= wadiz.order.payment.FundingWeb.html(n[5]) %></span>
                                <i class="fa-solid fa-chevron-down support-faq-chevron"></i>
                            </div>
                        </div>
                        <div class="faq-answer" style="white-space:pre-wrap;"><%= wadiz.order.payment.FundingWeb.html(n[3]) %></div>
                    </div>
                <% }} %>
            </div>

            <!-- ===========================================================
                 [탭 1] 자주 묻는 질문 (FAQ 아코디언)
                 =========================================================== -->
            <div class="mypage-tab-content" id="sup-tab-faq">
                <div class="faq-cat-pills">
                    <button type="button" class="faq-pill-btn active" data-support-action="category" data-support-category="ALL">전체보기</button>
                    <button type="button" class="faq-pill-btn" data-support-action="category" data-support-category="결제/환불">💳 결제 · 취소 · 환불</button>
                    <button type="button" class="faq-pill-btn" data-support-action="category" data-support-category="배송/리워드">🚚 리워드 · 배송</button>
                    <button type="button" class="faq-pill-btn" data-support-action="category" data-support-category="회원/계정">👤 회원 · 소셜로그인</button>
                    <button type="button" class="faq-pill-btn" data-support-action="category" data-support-category="메이커/입점">🛠️ 메이커 · 프로젝트 개설</button>
                </div>

                <div id="faqListContainer">
                <% for (String[] f : onlyFaqs) {
                        boolean isTargetFaq = targetNoticeId.equals(f[0]);
                        boolean isPinnedFaq = "1".equals(f[4]);
                    %>
                    <div class="faq-item <%= isTargetFaq ? "open" : "" %>" data-cat="ALL" id="notice-item-<%= f[0] %>">
                        <div class="faq-question" data-support-action="faq-toggle">
                            <div>
                                <span class="faq-q-badge">FAQ</span>
                                <% if (isPinnedFaq) { %><span class="faq-q-badge" style="background:#fff3bf; color:#e67700;">고정</span><% } %>
                                <%= wadiz.order.payment.FundingWeb.html(f[2]) %>
                            </div>
                            <div style="display:flex; align-items:center; gap:10px; font-size:12px; color:#868e96;">
                                <span><%= wadiz.order.payment.FundingWeb.html(f[5]) %></span>
                                <i class="fa-solid fa-chevron-down support-faq-chevron"></i>
                            </div>
                        </div>
                        <div class="faq-answer" style="white-space:pre-wrap;"><%= wadiz.order.payment.FundingWeb.html(f[3]) %></div>
                    </div>
                    <% } %>
                    <!-- FAQ 1 -->
                    <div class="faq-item open" data-cat="결제/환불">
                        <div class="faq-question" data-support-action="faq-toggle">
                            <div><span class="faq-q-badge">결제/환불</span>Q. 참여했던 펀딩을 취소(환불)하고 싶은데 어떻게 하나요?</div>
                            <i class="fa-solid fa-chevron-down support-faq-chevron"></i>
                        </div>
                        <div class="faq-answer">
                            프로젝트 종료일 전까지는 언제든지 <strong>[마이페이지 &gt; 주문·펀딩 참여 내역]</strong> 또는 <strong>[주문 상세 보기]</strong> 화면 우측의 <strong>[펀딩 취소]</strong> 버튼을 눌러 즉시 전액 환불 처리하실 수 있습니다. 취소 즉시 해당 프로젝트의 누적 모금액에서도 자동 차감됩니다.
                        </div>
                    </div>

                    <!-- FAQ 2 -->
                    <div class="faq-item" data-cat="결제/환불">
                        <div class="faq-question" data-support-action="faq-toggle">
                            <div><span class="faq-q-badge">결제/환불</span>Q. 어떤 결제 수단을 지원하나요? (카카오페이, 네이버페이, 카드)</div>
                            <i class="fa-solid fa-chevron-down support-faq-chevron"></i>
                        </div>
                        <div class="faq-answer">
                            S-M-L 주문서에서는 <strong>① 신용/체크카드 앱카드 간편결제(2~6개월 무이자 할부), ② 카카오페이(PortOne 실시간 결제 연동), ③ 네이버페이(결제 금액의 1% 포인트 적립)</strong> 총 3가지 결제 수단을 모두 지원합니다.
                        </div>
                    </div>

                    <!-- FAQ 3 -->
                    <div class="faq-item" data-cat="결제/환불">
                        <div class="faq-question" data-support-action="faq-toggle">
                            <div><span class="faq-q-badge">결제/환불</span>Q. 프로젝트가 목표 금액을 달성하지 못하면 어떻게 되나요?</div>
                            <i class="fa-solid fa-chevron-down support-faq-chevron"></i>
                        </div>
                        <div class="faq-answer">
                            S-M-L은 <strong>100% 안심 펀딩 보증제</strong>를 운영하고 있습니다. 만약 프로젝트가 마감일까지 목표 금액을 달성하지 못하거나 메이커의 사정으로 리워드 발송이 지연될 경우 결제하신 금액은 수수료 없이 100% 전액 환불됩니다.
                        </div>
                    </div>

                    <!-- FAQ 4 -->
                    <div class="faq-item" data-cat="배송/리워드">
                        <div class="faq-question" data-support-action="faq-toggle">
                            <div><span class="faq-q-badge">배송/리워드</span>Q. 리워드 발송 시작일과 배송 진행 상황은 어디서 확인하나요?</div>
                            <i class="fa-solid fa-chevron-down support-faq-chevron"></i>
                        </div>
                        <div class="faq-answer">
                            각 프로젝트 상세 페이지 우측의 <strong>[📅 프로젝트 진행 일정 타임라인]</strong>에서 남은 기간과 예상 발송 시작일(마감 후 7일 이내 순차 발송)을 확인하실 수 있으며, 내 주문 건의 배송지 정보는 마이페이지에서 상시 조회가 가능합니다.
                        </div>
                    </div>

                    <!-- FAQ 5 -->
                    <div class="faq-item" data-cat="배송/리워드">
                        <div class="faq-question" data-support-action="faq-toggle">
                            <div><span class="faq-q-badge">배송/리워드</span>Q. 여러 개의 리워드 옵션을 장바구니에 담아서 한 번에 볼 수 있나요?</div>
                            <i class="fa-solid fa-chevron-down support-faq-chevron"></i>
                        </div>
                        <div class="faq-answer">
                            네! 상세 페이지에서 원하는 리워드 옵션(슈퍼얼리버드 싱글, 더블, 패밀리 등)과 수량을 조절한 뒤 <strong>[🛒 선택한 리워드 장바구니 담기]</strong>를 누르시면 장바구니 페이지에서 수량 변경 및 개별 주문 진행이 가능합니다.
                        </div>
                    </div>

                    <!-- FAQ 6 -->
                    <div class="faq-item" data-cat="회원/계정">
                        <div class="faq-question" data-support-action="faq-toggle">
                            <div><span class="faq-q-badge">회원/계정</span>Q. 카카오, 네이버, 구글 계정으로 별도 가입 없이 로그인이 가능한가요?</div>
                            <i class="fa-solid fa-chevron-down support-faq-chevron"></i>
                        </div>
                        <div class="faq-answer">
                            가능합니다. 로그인 페이지 하단의 <strong>[카카오], [네이버], [Google] 간편 로그인 버튼</strong>을 클릭해 동의하기를 누르시면, 최초 1회 자동으로 S-M-L 서포터 계정이 생성되며 이후 클릭 한 번으로 즉시 로그인됩니다.
                        </div>
                    </div>

                    <!-- FAQ 7 -->
                    <div class="faq-item" data-cat="회원/계정">
                        <div class="faq-question" data-support-action="faq-toggle">
                            <div><span class="faq-q-badge">회원/계정</span>Q. 개인정보나 기본 배송지 주소, 비밀번호를 수정하려면 어떻게 하나요?</div>
                            <i class="fa-solid fa-chevron-down support-faq-chevron"></i>
                        </div>
                        <div class="faq-answer">
                            <strong>[마이페이지 &gt; ⚙️ 개인정보 수정]</strong> 탭으로 이동하신 후, 회원님의 개인정보 보호를 위해 현재 비밀번호를 1회 재확인하시면 이름, 이메일, 휴대폰 번호, 기본 배송지 주소(카카오 우편번호 연동), 새 비밀번호를 안전하게 변경하실 수 있습니다.
                        </div>
                    </div>

                    <!-- FAQ 8 -->
                    <div class="faq-item" data-cat="메이커/입점">
                        <div class="faq-question" data-support-action="faq-toggle">
                            <div><span class="faq-q-badge">메이커/입점</span>Q. 내가 만든 아이디어 상품을 펀딩 프로젝트로 오픈하려면 어떻게 하나요?</div>
                            <i class="fa-solid fa-chevron-down support-faq-chevron"></i>
                        </div>
                        <div class="faq-answer">
                            상단 메뉴의 <strong>[메이커 스튜디오 🛠️]</strong>로 이동하시면 프로젝트 제목, 카테고리, 목표 금액, 대표 썸네일(URL 또는 내 PC 사진 파일 업로드)을 입력해 심사 제출(PENDING)을 하실 수 있습니다. 총괄 관리자가 승인(APPROVED)하면 즉시 메인 스토어에 노출됩니다.
                        </div>
                    </div>
                </div>
            </div>

            <!-- ===========================================================
                 [탭 2] 1:1 고객 문의 게시판 (Q&A 리스트 & 답변 확인)
                 =========================================================== -->
            <div class="mypage-tab-content" id="sup-tab-qna">
                
                <!-- 게시판 카테고리 필터 바 -->
                <div class="support-qna-filter-heading">
                    <div class="filter-bar support-qna-filters">
                        <a href="Support.wa?tab=qna&qnaCat=ALL" class="filter-btn <%= "ALL".equals(qnaCat) ? "active" : "" %>">전체 문의 (<%= qnaList.size() %>)</a>
                        <a href="Support.wa?tab=qna&qnaCat=결제/환불" class="filter-btn <%= "결제/환불".equals(qnaCat) ? "active" : "" %>">💳 결제/환불</a>
                        <a href="Support.wa?tab=qna&qnaCat=배송/리워드" class="filter-btn <%= "배송/리워드".equals(qnaCat) ? "active" : "" %>">🚚 배송/리워드</a>
                        <a href="Support.wa?tab=qna&qnaCat=회원/계정" class="filter-btn <%= "회원/계정".equals(qnaCat) ? "active" : "" %>">👤 회원/계정</a>
                        <a href="Support.wa?tab=qna&qnaCat=메이커/입점" class="filter-btn <%= "메이커/입점".equals(qnaCat) ? "active" : "" %>">🛠️ 메이커/입점</a>
                    </div>
                    <div class="support-qna-count">
                        답변완료 <strong class="support-qna-answered-count"><%= answeredCount %></strong>건 &nbsp;|&nbsp; 답변대기 <strong class="support-qna-waiting-count"><%= waitingCount %></strong>건
                    </div>
                </div>

                <!-- 문의글 아코디언 목록 -->
                <% if (qnaList.isEmpty()) { %>
                    <div class="panel support-qna-empty">
                        등록된 문의 게시글이 없습니다. 우측 상단의 <strong>[✏️ 관리자 1:1 문의글 작성하기]</strong> 버튼을 눌러 첫 질문을 남겨보세요!
                    </div>
                <% } else { 
                    for (String[] q : qnaList) { 
                        int qId = Integer.parseInt(q[0]);
                        String qCat = q[1];
                        String qWriterId = q[2];
                        String qWriterName = q[3];
                        String qTitle = q[4];
                        String qContent = q[5];
                        boolean isSecret = "1".equals(q[6]);
                        String qAnswer = q[7];
                        boolean isAnswered = "ANSWERED".equalsIgnoreCase(q[8]);
                        String qDate = q[9];
                        String aDate = q[10];

                        boolean isOwner = (currentUserId != null && !currentUserId.isEmpty() && currentUserId.equals(qWriterId));
                        boolean canRead = !isSecret || isOwner || isAdmin;
                %>
                    <div class="qna-board-card">
                        <div class="qna-row-header" data-support-action="qna-toggle" data-can-read="<%= canRead %>">
                            <div class="support-qna-title-row">
                                <% if (isAnswered) { %>
                                    <span class="badge APPROVED support-qna-status">✔ 답변완료</span>
                                <% } else { %>
                                    <span class="badge PENDING support-qna-status">⏳ 답변대기</span>
                                <% } %>
                                <span class="support-qna-category">[<%= qCat %>]</span>
                                <div class="support-qna-title">
                                    <% if (isSecret) { %>
                                        <i class="fa-solid fa-lock support-qna-secret-icon"></i>
                                    <% } %>
                                    <%= (!canRead) ? "비밀글입니다. (작성자와 관리자만 열람 가능)" : qTitle %>
                                </div>
                            </div>
                            <div class="support-qna-meta">
                                <span>👤 <%= qWriterName %></span>
                                <span><%= qDate %></span>
                                <i class="fa-solid fa-chevron-down"></i>
                            </div>
                        </div>

                        <% if (canRead) { %>
                            <div class="qna-detail-body">
                                <!-- 질문 원문 -->
                                <div class="support-question-heading">
                                    <div class="support-question-text"><strong class="support-question-label">Q.</strong> <%= qContent %></div>
                                    <% if (isOwner || isAdmin) { %>
                                        <form action="Support.wa" method="post" data-support-action="delete" class="support-qna-status">
                                            <input type="hidden" name="mode" value="delete">
                                            <input type="hidden" name="qna_id" value="<%= qId %>">
                                            <button type="submit" class="btn-review-del">삭제</button>
                                        </form>
                                    <% } %>
                                </div>

                                <!-- 관리자 공식 답변 표시 영역 -->
                                <% if (isAnswered && !qAnswer.isEmpty()) { %>
                                    <div class="qna-admin-reply-box">
                                        <div class="support-reply-heading">
                                            <span class="support-reply-label">
                                                🎧 S-M-L 고객센터 공식 답변
                                            </span>
                                            <span class="support-reply-date"><%= aDate %></span>
                                        </div>
                                        <div class="support-reply-text"><%= qAnswer %></div>
                                    </div>
                                <% } else { %>
                                    <div class="support-reply-empty">
                                        ⏳ 현재 담당 부서에서 문의 내용을 확인하고 있습니다. 조금만 기다려 주세요!
                                    </div>
                                <% } %>

                                <!-- 관리자로 로그인한 경우 즉시 답변 작성/수정 폼 노출 -->
                                <% if (isAdmin) { %>
                                    <form action="Support.wa" method="post" class="support-reply-form">
                                        <input type="hidden" name="mode" value="answer">
                                        <input type="hidden" name="qna_id" value="<%= qId %>">
                                        <div class="support-reply-form-label">
                                            ⚙️ [관리자 전용] 공식 답변 등록 / 수정하기
                                        </div>
                                        <textarea name="answer_content" rows="2" placeholder="서포터에게 안내할 공식 답변을 입력하세요." required class="support-reply-textarea"><%= qAnswer %></textarea>
                                        <div class="support-reply-actions">
                                            <button type="submit" class="btn-act btn-ok support-reply-submit">답변 저장 (ANSWERED)</button>
                                        </div>
                                    </form>
                                <% } %>
                            </div>
                        <% } %>
                    </div>
                <%  }
                   } %>
            </div>
        </div>

        <!-- ===============================================================
             오른쪽 사이드바: 고객센터 직통 안내 & 빠른 서비스 바로가기
             =============================================================== -->
        <aside class="support-sidebar">
            <div class="panel support-customer-panel">
                <div class="support-customer-label">CUSTOMER CENTER</div>
                <div class="support-customer-phone">1661-9056</div>
                <div class="support-customer-description">
                    • 평일: 09:00 ~ 18:00 (주말·공휴일 휴무)<br>
                    • 점심시간: 12:00 ~ 13:00<br>
                    • 이메일: <strong class="support-customer-email">help@sml-funding.kr</strong>
                </div>

                <button type="button" class="btn-pay support-customer-write" data-support-action="write-open">
                    ✏️ 관리자 1:1 문의 등록하기
                </button>
            </div>

            <div class="panel support-quick-panel">
                <div class="support-quick-title">⚡ 자주 찾는 셀프 서비스</div>
                <div class="support-quick-list">
                    <a href="MyPage.wa?tab=orders" class="support-quick-link">
                        <span>🔄 펀딩 결제 취소 · 환불 신청</span><span>→</span>
                    </a>
                    <a href="MyPage.wa?tab=profile" class="support-quick-link">
                        <span>🚚 기본 배송지 주소 변경</span><span>→</span>
                    </a>
                    <a href="Maker.wa" class="support-quick-link">
                        <span>🛠️ 메이커 프로젝트 개설 신청</span><span>→</span>
                    </a>
                </div>
            </div>
        </aside>

    </div>
</div>

<!-- 1:1 문의글 작성 모달 팝업 -->
<div id="qnaWriteModal" class="modal-overlay">
    <div class="modal-box support-write-modal">
        <button type="button" class="modal-close" data-support-action="write-close">&times;</button>
        <h3 class="support-write-title">✏️ 1:1 고객센터 문의 작성</h3>
        <p class="support-write-description">
            궁금하신 점이나 불편 사항을 남겨주시면 S-M-L 전담 매니저가 빠르게 답변해 드립니다.
        </p>

        <form action="Support.wa" method="post">
            <input type="hidden" name="mode" value="write">

            <div class="input-group support-write-grid">
                <div>
                    <label class="input-label">문의 유형 *</label>
                    <select name="category" class="input-field support-write-input">
                        <option value="결제/환불">💳 결제/환불 문의</option>
                        <option value="배송/리워드">🚚 배송/리워드 문의</option>
                        <option value="회원/계정">👤 회원/계정 문의</option>
                        <option value="메이커/입점">🛠️ 메이커/입점 문의</option>
                    </select>
                </div>
                <div>
                    <label class="input-label">작성자 성함 *</label>
                    <input type="text" name="writer_name" class="input-field support-write-input" value="<%= currentUserName.isEmpty() ? "김재민" : currentUserName %>" required>
                </div>
            </div>

            <div class="input-group">
                <label class="input-label">문의 제목 *</label>
                <input type="text" name="title" class="input-field" placeholder="문의하실 제목을 입력해 주세요" required>
            </div>

            <div class="input-group">
                <label class="input-label">상세 문의 내용 *</label>
                <textarea name="content" class="input-field support-write-textarea" rows="4" placeholder="주문번호나 프로젝트명을 함께 적어주시면 더욱 정확한 안내가 가능합니다." required></textarea>
            </div>

            <label class="support-secret-label">
                <input type="checkbox" name="is_secret" value="1" class="support-secret-checkbox">
                🔒 비밀글로 작성하기 (작성자 본인과 관리자만 내용을 볼 수 있습니다)
            </label>

            <button type="submit" class="btn-login support-write-submit">문의글 등록하기</button>
        </form>
    </div>
</div>

<%@ include file="wadiz_footer.jsp" %>

<script src="<%= request.getContextPath() %>/js/wadiz_support.js?v=1"></script>
</body>
</html>