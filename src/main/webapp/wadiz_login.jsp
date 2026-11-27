<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%
    String resetToken = request.getParameter("resetToken");
    boolean showResetForm = resetToken != null
            && resetToken.matches("[A-Za-z0-9_-]{43}");

    if (showResetForm) {
        response.setHeader("Cache-Control", "no-store");
        response.setHeader("Referrer-Policy", "no-referrer");
    }
%>
<%
    String returnUrl = request.getParameter("returnUrl") != null ? request.getParameter("returnUrl") : "";
    String error = request.getParameter("error");
%>
<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><%= showResetForm ? "비밀번호 재설정" : "로그인 - S-M-L" %></title>
    <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css" />
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/wadiz_style.css?v=5">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/member_mypage.css?v=1">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/responsive.css?v=1">

    <!-- 카카오 / 네이버 / 구글 공식 JS SDK -->
    <script src="https://developers.kakao.com/sdk/js/kakao.js"></script>
    <script src="https://static.nid.naver.com/js/naveridlogin_js_sdk_2.0.2.js"></script>
    <script src="https://accounts.google.com/gsi/client" async defer></script>
</head>
<body>
<% if (showResetForm) { %>
    <h1>비밀번호 재설정</h1>
    <form action="<%= request.getContextPath() %>/LoginAction.wa" method="post">
        <input type="hidden" name="mode" value="resetPassword">
        <input type="hidden" name="resetToken" value="<%= resetToken %>">

        <p>
            <label for="resetNewPassword">새 비밀번호</label>
            <input type="password" id="resetNewPassword" name="newPassword"
                   autocomplete="new-password" required>
        </p>
        <p>
            <label for="resetConfirmPassword">새 비밀번호 확인</label>
            <input type="password" id="resetConfirmPassword" name="confirmPassword"
                   autocomplete="new-password" required>
        </p>
        <button type="submit">비밀번호 변경</button>
    </form>
<% } else { %>

<!-- 상단 심플 헤더 -->
<header>
    <div class="inner login-header-inner">
        <a href="Main.wa" class="logo">S-M-L</a>
        <div class="login-header-links">
            <a href="Join.wa" class="login-header-join">회원가입</a>
            <a href="Main.wa" class="login-header-home">← 메인 스토어로 돌아가기</a>
        </div>
    </div>
</header>

<!-- 메인 2단 스플릿 컨테이너 -->
<div class="login-page-container">
    <div class="login-split-box">

        <!-- 왼쪽: S-M-L 브랜드 배너 & 서포터 혜택 안내 -->
        <div class="login-promo-side">
            <div>
                <span class="promo-badge">✨ S-M-L CROWDFUNDING</span>
                <h2 class="promo-title">세상에 없던 아이디어,<br>당신의 펀딩으로 현실이 됩니다.</h2>
                <p class="promo-desc">
                    S-M-L은 혁신적인 메이커와 안목 있는 서포터를 연결하는<br>대한민국 대표 크라우드펀딩 플랫폼입니다.
                </p>

                <div class="promo-benefit-list">
                    <div class="promo-benefit-item">
                        <div class="promo-benefit-icon"><i class="fa-solid fa-gift"></i></div>
                        <div>
                            <strong class="promo-benefit-title">신규 가입 즉시 웰컴 쿠폰팩 지급</strong>
                            <span class="promo-benefit-desc">첫 펀딩 응원 3,000원 할인 + 무료배송 혜택</span>
                        </div>
                    </div>
                    <div class="promo-benefit-item">
                        <div class="promo-benefit-icon"><i class="fa-solid fa-shield-halved"></i></div>
                        <div>
                            <strong class="promo-benefit-title">S-M-L 100% 안심 펀딩 보증제</strong>
                            <span class="promo-benefit-desc">프로젝트 미달성 또는 지연 시 결제금 전액 반환</span>
                        </div>
                    </div>
                    <div class="promo-benefit-item">
                        <div class="promo-benefit-icon"><i class="fa-solid fa-bolt"></i></div>
                        <div>
                            <strong class="promo-benefit-title">슈퍼얼리버드 최대 50% 가격 혜택</strong>
                            <span class="promo-benefit-desc">오직 S-M-L 서포터에게만 제공되는 단독 리워드</span>
                        </div>
                    </div>
                </div>
            </div>

            <!-- 하단 플랫폼 실시간 신뢰 지표 -->
            <div class="promo-stats-grid">
                <div>
                    <div class="promo-stat-num">5.1억+</div>
                    <div class="promo-stat-label">누적 펀딩 달성액</div>
                </div>
                <div class="promo-stat-mid">
                    <div class="promo-stat-num">98.4%</div>
                    <div class="promo-stat-label">서포터 리워드 만족도</div>
                </div>
                <div>
                    <div class="promo-stat-num">7,600명+</div>
                    <div class="promo-stat-label">누적 참여 서포터</div>
                </div>
            </div>
        </div>

        <!-- 오른쪽: 로그인 입력 폼 -->
        <div class="login-form-side">
            <div class="login-form-intro">
                <h3 class="login-form-title">반가워요, 서포터님! 👋</h3>
                <p class="login-form-sub">S-M-L 계정으로 로그인하고 다양한 프로젝트를 만나보세요.</p>
            </div>

            <% if ("1".equals(error)) { %>
                <div class="login-error-box">
                    ⚠️ 아이디 또는 비밀번호가 일치하지 않습니다.
                </div>
            <% } %>

            <form action="LoginAction.wa" method="post" onsubmit="handleLoginSubmit()">
                <input type="hidden" name="returnUrl" value="<%= returnUrl %>">

                <div class="input-group">
                    <label class="input-label" for="login_id">아이디</label>
                    <input type="text" id="login_id" name="userId" class="input-field" placeholder="아이디를 입력해 주세요" required autofocus>
                    <input type="hidden" name="isMobile" id="loginIsMobile" value="false">
                </div>

                <div class="input-group">
                    <label class="input-label" for="login_pw">비밀번호</label>
                    <input type="password" id="login_pw" name="password" class="input-field" placeholder="비밀번호를 입력해 주세요" required>
                </div>

                <div class="login-options">
                    <label class="remember-label">
                        <input type="checkbox" id="rememberIdChk"> 아이디 저장
                    </label>
                    <div class="ip-security">
                        <span>IP 보안</span>
                        <label class="switch">
                            <input type="checkbox" checked>
                            <span class="slider"></span>
                        </label>
                    </div>
                </div>

                <button type="submit" class="btn-login btn-login--submit">로그인</button>
            </form>

            <!-- 아이디 찾기 / 비밀번호 찾기 / 회원가입 -->
            <div class="find-links">
                <a onclick="openFindModal('id')">아이디 찾기</a>
                <span class="divider">|</span>
                <a onclick="openFindModal('pw')">비밀번호 찾기</a>
                <span class="divider">|</span>
                <a href="Join.wa" class="signup-highlight">회원가입</a>
            </div>

            <!-- 실제 OAuth 2.0 간편 로그인 버튼 -->
            <div class="social-login-divider">
                <span>또는 간편 로그인</span>
            </div>
            <div class="social-btn-row">
                <button type="button" class="btn-social btn-social--kakao" onclick="loginWithKakao()">
                    <i class="fa-solid fa-comment"></i> 카카오
                </button>
                <button type="button" class="btn-social btn-social--naver" onclick="loginWithNaver()">
                    <strong class="social-naver-n">N</strong> 네이버
                </button>
                <button type="button" class="btn-social btn-social--google" onclick="loginWithGoogle()">
                    <i class="fa-brands fa-google social-google-icon"></i> Google
                </button>
            </div>

            <!-- 네이버 SDK 내부용 숨김 버튼 & 백엔드(LoginAction.wa) 자동 전송 폼 -->
            <div id="naverIdLogin" class="is-hidden"></div>
            <form id="realSocialLoginForm" action="LoginAction.wa" method="post" class="is-hidden">
                <input type="hidden" name="mode" value="socialLogin">
                <input type="hidden" name="provider" id="real_social_provider">
                <input type="hidden" name="social_email" id="real_social_email">
                <input type="hidden" name="social_name" id="real_social_name">
                <input type="hidden" name="returnUrl" value="<%= returnUrl %>">
            </form>
        </div>

    </div>
</div>

<!-- 아이디 / 비밀번호 찾기 모달 팝업 -->
<div id="findAccountModal" class="modal-overlay">
    <div class="modal-box">
        <button type="button" class="modal-close" onclick="closeFindModal()">&times;</button>
        <div class="modal-tabs">
            <div id="tabBtnId" class="modal-tab active" onclick="switchFindTab('id')">아이디 찾기</div>
            <div id="tabBtnPw" class="modal-tab" onclick="switchFindTab('pw')">비밀번호 찾기</div>
        </div>

        <div id="findIdForm">
            <p class="find-modal-desc">가입 시 등록한 이름과 휴대폰 번호를 입력해 주세요.</p>
            <div class="input-group">
                <label class="input-label">이름</label>
                <input type="text" id="find_id_name" class="input-field" placeholder="예: 김재민">
            </div>
            <div class="input-group">
                <label class="input-label">휴대폰 번호</label>
                <input type="text" id="find_id_phone" class="input-field" placeholder="예: 010-1234-5678">
            </div>
            <button type="button" class="btn-login" onclick="submitFindAccount('findId')">아이디 조회하기</button>
        </div>

        <div id="findPwForm" class="is-hidden">
            <p class="find-modal-desc">가입한 아이디, 이름, 휴대폰 번호를 입력해 주세요. 재설정 링크는 등록된 이메일로 보내드립니다.</p>
            <div class="input-group">
                <label class="input-label">아이디</label>
                <input type="text" id="find_pw_userid" class="input-field" placeholder="아이디 입력">
            </div>
            <div class="input-group">
                <label class="input-label">이름</label>
                <input type="text" id="find_pw_name" class="input-field" placeholder="이름 입력">
            </div>
            <div class="input-group">
                <label class="input-label">휴대폰 번호</label>
                <input type="text" id="find_pw_phone" class="input-field" placeholder="예: 010-1234-5678">
            </div>
            <button type="button" class="btn-login" onclick="submitFindAccount('findPw')">재설정 링크 받기</button>
        </div>

        <div id="findResultBox" class="result-box"></div>
    </div>
</div>

<%@ include file="wadiz_footer.jsp" %>

<script src="<%= request.getContextPath() %>/js/wadiz_login.js?v=2" defer></script>
<% } %>
</body>
</html>
