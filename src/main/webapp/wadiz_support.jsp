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
    <link rel="stylesheet" href="wadiz_style.css?v=10">
</head>
<body>

<header>
    <div class="inner" style="max-width:1200px;">
        <div style="display:flex; align-items:center; gap:14px;">
            <a href="Main.wa" class="logo">S-M-L 고객센터</a>
            <span style="font-size:12px; font-weight:800; background:#e6fcf5; color:#0ca678; padding:4px 10px; border-radius:20px;">소비자 FAQ · 문의 게시판</span>
        </div>
        <div style="display:flex; gap:16px; align-items:center;">
            <a href="Wish.wa" class="btn-header">찜 목록 💖</a>
            <a href="Cart.wa" class="btn-header">장바구니 🛒</a>
            <a href="MyPage.wa" class="btn-header">마이페이지</a>
            <a href="Main.wa" style="text-decoration:none; font-weight:700; color:#495057; font-size:14px;">← 메인 스토어로</a>
        </div>
    </div>
</header>

<!-- 상단 히어로 배너 & 통합 검색창 -->
<section class="support-hero">
    <div style="max-width:800px; margin:0 auto;">
        <span style="display:inline-block; background:rgba(0,196,196,0.2); color:#00c4c4; border:1px solid #00c4c4; font-size:12px; font-weight:800; padding:4px 12px; border-radius:20px; margin-bottom:10px;">
            🎧 S-M-L HELP CENTER
        </span>
        <h1 style="font-size:28px; font-weight:900; margin-bottom:8px;">무엇을 도와드릴까요?</h1>
        <p style="font-size:14px; color:#ced4da;">자주 묻는 질문(FAQ)을 빠르게 검색하거나 1:1 문의 게시판에 질문을 남겨주세요.</p>

        <div class="support-search-bar">
            <i class="fa-solid fa-magnifying-glass" style="color:#adb5bd; margin-right:10px;"></i>
            <input type="text" id="globalSupportSearch" placeholder="궁금한 내용을 입력하고 검색을 눌러보세요 (예: 환불은 언제 되나요?)" onkeydown="if(event.key==='Enter') askSupportAi()">
            <button type="button" onclick="askSupportAi()">✨ AI 검색</button>
        </div>

        <div id="aiSupportAnswerBox" style="display:none; max-width:580px; margin:14px auto 0; background:#fff; color:#212529; border-radius:14px; padding:18px 20px; text-align:left; box-shadow:0 8px 24px rgba(0,0,0,0.2); border:2px solid #00c4c4;">
            <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:8px;">
                <strong style="color:#00c4c4; font-size:13.5px;">🤖 S-M-L AI 자동 답변</strong>
                <button type="button" onclick="document.getElementById('aiSupportAnswerBox').style.display='none'" style="background:none; border:none; font-size:18px; color:#868e96; cursor:pointer;">&times;</button>
            </div>
            <div id="aiSupportAnswerText" style="font-size:13.5px; line-height:1.65; color:#212529;"></div>
        </div>
    </div>
</section>

<div class="container" style="max-width:1200px;">
    <% if ("1".equals(written)) { %>
        <div class="alert-toast" style="margin-top:20px;">✅ 문의글이 성공적으로 등록되었습니다! 담당자가 확인 후 빠르게 답변드리겠습니다.</div>
    <% } %>
    <% if ("1".equals(answered)) { %>
        <div class="alert-toast" style="margin-top:20px;">✅ 관리자 공식 답변이 정상적으로 등록되었습니다!</div>
    <% } %>

    <div class="support-layout-grid">
        
        <!-- ===============================================================
             왼쪽 메인 영역: 탭 1 (소비자 FAQ) & 탭 2 (1:1 문의 게시판)
             =============================================================== -->
        <div>
            <!-- 탭 스위치 -->
            <div style="display:flex; justify-content:space-between; align-items:center; border-bottom:2px solid #dee2e6; margin-bottom:20px;">
                <div class="mypage-tabs" style="border-bottom:none; margin-bottom:0;">
                    <button type="button" class="mypage-tab-btn" id="sup-btn-faq" onclick="switchSupportTab('faq')">
                        💡 자주 묻는 질문 (FAQ TOP 10)
                    </button>
                    <button type="button" class="mypage-tab-btn" id="sup-btn-qna" onclick="switchSupportTab('qna')">
                        📝 고객 문의 게시판 (<%= qnaList.size() %>)
                    </button>
                </div>

                <button type="button" onclick="openQnaWriteModal()" style="padding:9px 16px; background:#00c4c4; color:#fff; border:none; border-radius:8px; font-size:13px; font-weight:800; cursor:pointer; margin-bottom:6px;">
                    ✏️ 1:1 문의글 작성하기
                </button>
            </div>

            <!-- ===========================================================
                 [탭 1] 자주 묻는 질문 (FAQ 아코디언)
                 =========================================================== -->
            <div class="mypage-tab-content" id="sup-tab-faq">
                <div class="faq-cat-pills">
                    <button type="button" class="faq-pill-btn active" onclick="filterFaqCat('ALL', this)">전체보기</button>
                    <button type="button" class="faq-pill-btn" onclick="filterFaqCat('결제/환불', this)">💳 결제 · 취소 · 환불</button>
                    <button type="button" class="faq-pill-btn" onclick="filterFaqCat('배송/리워드', this)">🚚 리워드 · 배송</button>
                    <button type="button" class="faq-pill-btn" onclick="filterFaqCat('회원/계정', this)">👤 회원 · 소셜로그인</button>
                    <button type="button" class="faq-pill-btn" onclick="filterFaqCat('메이커/입점', this)">🛠️ 메이커 · 프로젝트 개설</button>
                </div>

                <div id="faqListContainer">
                    <!-- FAQ 1 -->
                    <div class="faq-item open" data-cat="결제/환불">
                        <div class="faq-question" onclick="toggleFaq(this)">
                            <div><span class="faq-q-badge">결제/환불</span>Q. 참여했던 펀딩을 취소(환불)하고 싶은데 어떻게 하나요?</div>
                            <i class="fa-solid fa-chevron-down" style="color:#adb5bd;"></i>
                        </div>
                        <div class="faq-answer">
                            프로젝트 종료일 전까지는 언제든지 <strong>[마이페이지 &gt; 주문·펀딩 참여 내역]</strong> 또는 <strong>[주문 상세 보기]</strong> 화면 우측의 <strong>[펀딩 취소]</strong> 버튼을 눌러 즉시 전액 환불 처리하실 수 있습니다. 취소 즉시 해당 프로젝트의 누적 모금액에서도 자동 차감됩니다.
                        </div>
                    </div>

                    <!-- FAQ 2 -->
                    <div class="faq-item" data-cat="결제/환불">
                        <div class="faq-question" onclick="toggleFaq(this)">
                            <div><span class="faq-q-badge">결제/환불</span>Q. 어떤 결제 수단을 지원하나요? (카카오페이, 네이버페이, 카드)</div>
                            <i class="fa-solid fa-chevron-down" style="color:#adb5bd;"></i>
                        </div>
                        <div class="faq-answer">
                            S-M-L 주문서에서는 <strong>① 신용/체크카드 앱카드 간편결제(2~6개월 무이자 할부), ② 카카오페이(PortOne 실시간 결제 연동), ③ 네이버페이(결제 금액의 1% 포인트 적립)</strong> 총 3가지 결제 수단을 모두 지원합니다.
                        </div>
                    </div>

                    <!-- FAQ 3 -->
                    <div class="faq-item" data-cat="결제/환불">
                        <div class="faq-question" onclick="toggleFaq(this)">
                            <div><span class="faq-q-badge">결제/환불</span>Q. 프로젝트가 목표 금액을 달성하지 못하면 어떻게 되나요?</div>
                            <i class="fa-solid fa-chevron-down" style="color:#adb5bd;"></i>
                        </div>
                        <div class="faq-answer">
                            S-M-L은 <strong>100% 안심 펀딩 보증제</strong>를 운영하고 있습니다. 만약 프로젝트가 마감일까지 목표 금액을 달성하지 못하거나 메이커의 사정으로 리워드 발송이 지연될 경우 결제하신 금액은 수수료 없이 100% 전액 환불됩니다.
                        </div>
                    </div>

                    <!-- FAQ 4 -->
                    <div class="faq-item" data-cat="배송/리워드">
                        <div class="faq-question" onclick="toggleFaq(this)">
                            <div><span class="faq-q-badge">배송/리워드</span>Q. 리워드 발송 시작일과 배송 진행 상황은 어디서 확인하나요?</div>
                            <i class="fa-solid fa-chevron-down" style="color:#adb5bd;"></i>
                        </div>
                        <div class="faq-answer">
                            각 프로젝트 상세 페이지 우측의 <strong>[📅 프로젝트 진행 일정 타임라인]</strong>에서 남은 기간과 예상 발송 시작일(마감 후 7일 이내 순차 발송)을 확인하실 수 있으며, 내 주문 건의 배송지 정보는 마이페이지에서 상시 조회가 가능합니다.
                        </div>
                    </div>

                    <!-- FAQ 5 -->
                    <div class="faq-item" data-cat="배송/리워드">
                        <div class="faq-question" onclick="toggleFaq(this)">
                            <div><span class="faq-q-badge">배송/리워드</span>Q. 여러 개의 리워드 옵션을 장바구니에 담아서 한 번에 볼 수 있나요?</div>
                            <i class="fa-solid fa-chevron-down" style="color:#adb5bd;"></i>
                        </div>
                        <div class="faq-answer">
                            네! 상세 페이지에서 원하는 리워드 옵션(슈퍼얼리버드 싱글, 더블, 패밀리 등)과 수량을 조절한 뒤 <strong>[🛒 선택한 리워드 장바구니 담기]</strong>를 누르시면 장바구니 페이지에서 수량 변경 및 개별 주문 진행이 가능합니다.
                        </div>
                    </div>

                    <!-- FAQ 6 -->
                    <div class="faq-item" data-cat="회원/계정">
                        <div class="faq-question" onclick="toggleFaq(this)">
                            <div><span class="faq-q-badge">회원/계정</span>Q. 카카오, 네이버, 구글 계정으로 별도 가입 없이 로그인이 가능한가요?</div>
                            <i class="fa-solid fa-chevron-down" style="color:#adb5bd;"></i>
                        </div>
                        <div class="faq-answer">
                            가능합니다. 로그인 페이지 하단의 <strong>[카카오], [네이버], [Google] 간편 로그인 버튼</strong>을 클릭해 동의하기를 누르시면, 최초 1회 자동으로 S-M-L 서포터 계정이 생성되며 이후 클릭 한 번으로 즉시 로그인됩니다.
                        </div>
                    </div>

                    <!-- FAQ 7 -->
                    <div class="faq-item" data-cat="회원/계정">
                        <div class="faq-question" onclick="toggleFaq(this)">
                            <div><span class="faq-q-badge">회원/계정</span>Q. 개인정보나 기본 배송지 주소, 비밀번호를 수정하려면 어떻게 하나요?</div>
                            <i class="fa-solid fa-chevron-down" style="color:#adb5bd;"></i>
                        </div>
                        <div class="faq-answer">
                            <strong>[마이페이지 &gt; ⚙️ 개인정보 수정]</strong> 탭으로 이동하신 후, 회원님의 개인정보 보호를 위해 현재 비밀번호를 1회 재확인하시면 이름, 이메일, 휴대폰 번호, 기본 배송지 주소(카카오 우편번호 연동), 새 비밀번호를 안전하게 변경하실 수 있습니다.
                        </div>
                    </div>

                    <!-- FAQ 8 -->
                    <div class="faq-item" data-cat="메이커/입점">
                        <div class="faq-question" onclick="toggleFaq(this)">
                            <div><span class="faq-q-badge">메이커/입점</span>Q. 내가 만든 아이디어 상품을 펀딩 프로젝트로 오픈하려면 어떻게 하나요?</div>
                            <i class="fa-solid fa-chevron-down" style="color:#adb5bd;"></i>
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
                <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:14px; flex-wrap:wrap; gap:10px;">
                    <div class="filter-bar" style="margin-bottom:0;">
                        <a href="Support.wa?tab=qna&qnaCat=ALL" class="filter-btn <%= "ALL".equals(qnaCat) ? "active" : "" %>">전체 문의 (<%= qnaList.size() %>)</a>
                        <a href="Support.wa?tab=qna&qnaCat=결제/환불" class="filter-btn <%= "결제/환불".equals(qnaCat) ? "active" : "" %>">💳 결제/환불</a>
                        <a href="Support.wa?tab=qna&qnaCat=배송/리워드" class="filter-btn <%= "배송/리워드".equals(qnaCat) ? "active" : "" %>">🚚 배송/리워드</a>
                        <a href="Support.wa?tab=qna&qnaCat=회원/계정" class="filter-btn <%= "회원/계정".equals(qnaCat) ? "active" : "" %>">👤 회원/계정</a>
                        <a href="Support.wa?tab=qna&qnaCat=메이커/입점" class="filter-btn <%= "메이커/입점".equals(qnaCat) ? "active" : "" %>">🛠️ 메이커/입점</a>
                    </div>
                    <div style="font-size:12.5px; color:#868e96; font-weight:700;">
                        답변완료 <strong style="color:#00c4c4;"><%= answeredCount %></strong>건 &nbsp;|&nbsp; 답변대기 <strong style="color:#f08c00;"><%= waitingCount %></strong>건
                    </div>
                </div>

                <!-- 문의글 아코디언 목록 -->
                <% if (qnaList.isEmpty()) { %>
                    <div class="panel" style="padding:50px; text-align:center; color:#868e96;">
                        등록된 문의 게시글이 없습니다. 우측 상단의 <strong>[✏️ 1:1 문의글 작성하기]</strong> 버튼을 눌러 첫 질문을 남겨보세요!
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
                        <div class="qna-row-header" onclick="toggleQnaCard(this, <%= canRead %>)">
                            <div style="display:flex; align-items:center; gap:10px; flex:1; min-width:0;">
                                <% if (isAnswered) { %>
                                    <span class="badge APPROVED" style="flex-shrink:0;">✔ 답변완료</span>
                                <% } else { %>
                                    <span class="badge PENDING" style="flex-shrink:0;">⏳ 답변대기</span>
                                <% } %>
                                <span style="font-size:12px; font-weight:800; color:#00c4c4; flex-shrink:0;">[<%= qCat %>]</span>
                                <div style="font-size:14.5px; font-weight:800; color:#212529; white-space:nowrap; overflow:hidden; text-overflow:ellipsis;">
                                    <% if (isSecret) { %>
                                        <i class="fa-solid fa-lock" style="color:#adb5bd; margin-right:4px; font-size:12px;"></i>
                                    <% } %>
                                    <%= (!canRead) ? "비밀글입니다. (작성자와 관리자만 열람 가능)" : qTitle %>
                                </div>
                            </div>
                            <div style="display:flex; align-items:center; gap:14px; font-size:12.5px; color:#868e96; flex-shrink:0;">
                                <span>👤 <%= qWriterName %></span>
                                <span><%= qDate %></span>
                                <i class="fa-solid fa-chevron-down"></i>
                            </div>
                        </div>

                        <% if (canRead) { %>
                            <div class="qna-detail-body">
                                <!-- 질문 원문 -->
                                <div style="display:flex; justify-content:space-between; align-items:flex-start; gap:12px;">
                                    <div style="font-size:14px; color:#212529; line-height:1.65; white-space:pre-line;"><strong style="color:#00c4c4; font-size:15px;">Q.</strong> <%= qContent %></div>
                                    <% if (isOwner || isAdmin) { %>
                                        <form action="Support.wa" method="post" onsubmit="return confirm('이 문의글을 삭제하시겠습니까?');" style="flex-shrink:0;">
                                            <input type="hidden" name="mode" value="delete">
                                            <input type="hidden" name="qna_id" value="<%= qId %>">
                                            <button type="submit" class="btn-review-del">삭제</button>
                                        </form>
                                    <% } %>
                                </div>

                                <!-- 관리자 공식 답변 표시 영역 -->
                                <% if (isAnswered && !qAnswer.isEmpty()) { %>
                                    <div class="qna-admin-reply-box">
                                        <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:8px;">
                                            <span style="font-size:13px; font-weight:900; color:#00c4c4;">
                                                🎧 S-M-L 고객센터 공식 답변
                                            </span>
                                            <span style="font-size:11.5px; color:#868e96;"><%= aDate %></span>
                                        </div>
                                        <div style="font-size:13.5px; color:#212529; line-height:1.65; white-space:pre-line;"><%= qAnswer %></div>
                                    </div>
                                <% } else { %>
                                    <div style="margin-top:14px; padding:12px 14px; background:#fff; border:1px dashed #ced4da; border-radius:8px; font-size:12.5px; color:#868e96;">
                                        ⏳ 현재 담당 부서에서 문의 내용을 확인하고 있습니다. 조금만 기다려 주세요!
                                    </div>
                                <% } %>

                                <!-- 관리자로 로그인한 경우 즉시 답변 작성/수정 폼 노출 -->
                                <% if (isAdmin) { %>
                                    <form action="Support.wa" method="post" style="margin-top:14px; padding-top:14px; border-top:1px solid #dee2e6;">
                                        <input type="hidden" name="mode" value="answer">
                                        <input type="hidden" name="qna_id" value="<%= qId %>">
                                        <div style="font-size:12.5px; font-weight:800; color:#212529; margin-bottom:6px;">
                                            ⚙️ [관리자 전용] 공식 답변 등록 / 수정하기
                                        </div>
                                        <textarea name="answer_content" rows="2" placeholder="서포터에게 안내할 공식 답변을 입력하세요." required style="width:100%; padding:10px 12px; border:1px solid #ced4da; border-radius:8px; font-size:13px; margin-bottom:8px;"><%= qAnswer %></textarea>
                                        <div style="text-align:right;">
                                            <button type="submit" class="btn-act btn-ok" style="padding:7px 14px;">답변 저장 (ANSWERED)</button>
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
        <aside style="display:flex; flex-direction:column; gap:16px; position:sticky; top:90px;">
            <div class="panel" style="margin-bottom:0; padding:22px;">
                <div style="font-size:13px; font-weight:800; color:#00c4c4; margin-bottom:4px;">CUSTOMER CENTER</div>
                <div style="font-size:26px; font-weight:900; color:#212529; margin-bottom:8px;">1661-9056</div>
                <div style="font-size:12.5px; color:#868e96; line-height:1.6; padding-bottom:14px; border-bottom:1px solid #f1f3f5;">
                    • 평일: 09:00 ~ 18:00 (주말·공휴일 휴무)<br>
                    • 점심시간: 12:00 ~ 13:00<br>
                    • 이메일: <strong style="color:#495057;">help@sml-funding.kr</strong>
                </div>

                <button type="button" class="btn-pay" style="margin-top:14px; padding:13px; font-size:14px;" onclick="openQnaWriteModal()">
                    ✏️ 1:1 문의 등록하기
                </button>
            </div>

            <div class="panel" style="margin-bottom:0; padding:20px;">
                <div style="font-size:14px; font-weight:900; color:#212529; margin-bottom:12px;">⚡ 자주 찾는 셀프 서비스</div>
                <div style="display:flex; flex-direction:column; gap:8px;">
                    <a href="MyPage.wa?tab=orders" style="padding:10px 12px; background:#f8f9fa; border:1px solid #e9ecef; border-radius:8px; font-size:13px; font-weight:700; color:#495057; text-decoration:none; display:flex; justify-content:space-between;">
                        <span>🔄 펀딩 결제 취소 · 환불 신청</span><span>→</span>
                    </a>
                    <a href="MyPage.wa?tab=profile" style="padding:10px 12px; background:#f8f9fa; border:1px solid #e9ecef; border-radius:8px; font-size:13px; font-weight:700; color:#495057; text-decoration:none; display:flex; justify-content:space-between;">
                        <span>🚚 기본 배송지 주소 변경</span><span>→</span>
                    </a>
                    <a href="Maker.wa" style="padding:10px 12px; background:#f8f9fa; border:1px solid #e9ecef; border-radius:8px; font-size:13px; font-weight:700; color:#495057; text-decoration:none; display:flex; justify-content:space-between;">
                        <span>🛠️ 메이커 프로젝트 개설 신청</span><span>→</span>
                    </a>
                </div>
            </div>
        </aside>

    </div>
</div>

<!-- 1:1 문의글 작성 모달 팝업 -->
<div id="qnaWriteModal" class="modal-overlay">
    <div class="modal-box" style="max-width:480px;">
        <button type="button" class="modal-close" onclick="closeQnaWriteModal()">&times;</button>
        <h3 style="font-size:19px; font-weight:900; margin-bottom:6px;">✏️ 1:1 고객센터 문의 작성</h3>
        <p style="font-size:13px; color:#868e96; margin-bottom:18px;">
            궁금하신 점이나 불편 사항을 남겨주시면 S-M-L 전담 매니저가 빠르게 답변해 드립니다.
        </p>

        <form action="Support.wa" method="post">
            <input type="hidden" name="mode" value="write">

            <div style="display:grid; grid-template-columns:1fr 1fr; gap:10px;" class="input-group">
                <div>
                    <label class="input-label">문의 유형 *</label>
                    <select name="category" class="input-field" style="padding:10px 12px;">
                        <option value="결제/환불">💳 결제/환불 문의</option>
                        <option value="배송/리워드">🚚 배송/리워드 문의</option>
                        <option value="회원/계정">👤 회원/계정 문의</option>
                        <option value="메이커/입점">🛠️ 메이커/입점 문의</option>
                    </select>
                </div>
                <div>
                    <label class="input-label">작성자 성함 *</label>
                    <input type="text" name="writer_name" class="input-field" value="<%= currentUserName.isEmpty() ? "김재민" : currentUserName %>" required style="padding:10px 12px;">
                </div>
            </div>

            <div class="input-group">
                <label class="input-label">문의 제목 *</label>
                <input type="text" name="title" class="input-field" placeholder="문의하실 제목을 입력해 주세요" required>
            </div>

            <div class="input-group">
                <label class="input-label">상세 문의 내용 *</label>
                <textarea name="content" class="input-field" rows="4" placeholder="주문번호나 프로젝트명을 함께 적어주시면 더욱 정확한 안내가 가능합니다." required style="resize:vertical;"></textarea>
            </div>

            <label style="display:flex; align-items:center; gap:8px; font-size:13px; font-weight:700; color:#495057; margin:10px 0 16px; cursor:pointer;">
                <input type="checkbox" name="is_secret" value="1" style="width:16px; height:16px; accent-color:#00c4c4;">
                🔒 비밀글로 작성하기 (작성자 본인과 관리자만 내용을 볼 수 있습니다)
            </label>

            <button type="submit" class="btn-login" style="margin-top:0;">문의글 등록하기</button>
        </form>
    </div>
</div>

<%@ include file="wadiz_footer.jsp" %>

<script>
const SUPPORT_GEMINI_KEY = "REMOVED";

window.addEventListener('DOMContentLoaded', () => {
    switchSupportTab('<%= initialTab %>');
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
    textEl.innerHTML = '<span style="color:#868e96;">🤖 AI가 답변을 작성 중입니다...</span>';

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
</script>
</body>
</html>