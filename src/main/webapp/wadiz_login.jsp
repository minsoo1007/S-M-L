<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%
    String returnUrl = request.getParameter("returnUrl") != null ? request.getParameter("returnUrl") : "";
    String error = request.getParameter("error");
%>
<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>로그인 - S-M-L</title>
    <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css" />
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <link rel="stylesheet" href="wadiz_style.css?v=5">
</head>
<body>

<!-- 상단 심플 헤더 -->
<header>
    <div class="inner" style="max-width:1200px;">
        <a href="Main.wa" class="logo">S-M-L</a>
        <div style="display:flex; gap:16px; align-items:center;">
            <a href="Join.wa" style="font-size:14px; font-weight:700; color:#00c4c4;">회원가입</a>
            <a href="Main.wa" style="font-size:14px; font-weight:700; color:#495057;">← 메인 스토어로 돌아가기</a>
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
                    S-M-L은 혁신적인 메이커와 안목 있는 서포터를 연결하는<br>대한민국 대표 크라우드펀딩 & 프리오더 플랫폼입니다.
                </p>

                <div class="promo-benefit-list">
                    <div class="promo-benefit-item">
                        <div class="promo-benefit-icon"><i class="fa-solid fa-gift"></i></div>
                        <div>
                            <strong style="display:block; font-size:13.5px;">신규 가입 즉시 웰컴 쿠폰팩 지급</strong>
                            <span style="font-size:12px; color:#adb5bd;">첫 펀딩 응원 3,000원 할인 + 무료배송 혜택</span>
                        </div>
                    </div>
                    <div class="promo-benefit-item">
                        <div class="promo-benefit-icon"><i class="fa-solid fa-shield-halved"></i></div>
                        <div>
                            <strong style="display:block; font-size:13.5px;">S-M-L 100% 안심 펀딩 보증제</strong>
                            <span style="font-size:12px; color:#adb5bd;">프로젝트 미달성 또는 지연 시 결제금 전액 반환</span>
                        </div>
                    </div>
                    <div class="promo-benefit-item">
                        <div class="promo-benefit-icon"><i class="fa-solid fa-bolt"></i></div>
                        <div>
                            <strong style="display:block; font-size:13.5px;">슈퍼얼리버드 최대 50% 가격 혜택</strong>
                            <span style="font-size:12px; color:#adb5bd;">오직 S-M-L 서포터에게만 제공되는 단독 리워드</span>
                        </div>
                    </div>
                </div>
            </div>

            <!-- 하단 플랫폼 실시간 신뢰 지표 -->
            <div class="promo-stats-grid">
                <div>
                    <div style="font-size:18px; font-weight:900; color:#00c4c4;">5.1억+</div>
                    <div style="font-size:11.5px; color:#adb5bd; margin-top:2px;">누적 펀딩 달성액</div>
                </div>
                <div style="border-left:1px solid rgba(255,255,255,0.12); border-right:1px solid rgba(255,255,255,0.12);">
                    <div style="font-size:18px; font-weight:900; color:#00c4c4;">98.4%</div>
                    <div style="font-size:11.5px; color:#adb5bd; margin-top:2px;">서포터 리워드 만족도</div>
                </div>
                <div>
                    <div style="font-size:18px; font-weight:900; color:#00c4c4;">7,600명+</div>
                    <div style="font-size:11.5px; color:#adb5bd; margin-top:2px;">누적 참여 서포터</div>
                </div>
            </div>
        </div>

        <!-- 오른쪽: 로그인 입력 폼 -->
        <div class="login-form-side">
            <div style="margin-bottom:24px;">
                <h3 style="font-size:22px; font-weight:900; color:#212529; margin-bottom:6px;">반가워요, 서포터님! 👋</h3>
                <p style="font-size:13.5px; color:#868e96;">S-M-L 계정으로 로그인하고 다양한 프로젝트를 만나보세요.</p>
            </div>

            <% if ("1".equals(error)) { %>
                <div style="background:#fff5f5; color:#e03131; border:1px solid #ffc9c9; padding:11px 14px; border-radius:10px; font-size:13px; font-weight:700; margin-bottom:16px;">
                    ⚠️ 아이디 또는 비밀번호가 일치하지 않습니다.
                </div>
            <% } %>

            <form action="LoginAction.wa" method="post" onsubmit="handleLoginSubmit()">
                <input type="hidden" name="returnUrl" value="<%= returnUrl %>">

                <div class="input-group">
                    <label class="input-label" for="login_id">아이디</label>
                    <input type="text" id="login_id" name="userId" class="input-field" placeholder="아이디를 입력해 주세요" required autofocus>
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

                <button type="submit" class="btn-login" style="margin-top:4px;">로그인</button>
            </form>

            <!-- 아이디 찾기 / 비밀번호 찾기 / 회원가입 -->
            <div class="find-links">
                <a onclick="openFindModal('id')">아이디 찾기</a>
                <span class="divider">|</span>
                <a onclick="openFindModal('pw')">비밀번호 찾기</a>
                <span class="divider">|</span>
                <a href="Join.wa" class="signup-highlight">회원가입</a>
            </div>

            <!-- 간편 로그인 UI (클릭 시 OAuth 2.0 연동 모달 호출) -->
            <div class="social-login-divider">
                <span>또는 간편 로그인</span>
            </div>
            <div class="social-btn-row">
                <button type="button" class="btn-social" style="background:#FEE500; color:#191919; border-color:#FEE500;" onclick="openSocialOAuthModal('KAKAO')">
                    <i class="fa-solid fa-comment"></i> 카카오
                </button>
                <button type="button" class="btn-social" style="background:#03C75A; color:#fff; border-color:#03C75A;" onclick="openSocialOAuthModal('NAVER')">
                    <strong style="font-family:Arial;">N</strong> 네이버
                </button>
                <button type="button" class="btn-social" style="background:#fff; color:#495057;" onclick="openSocialOAuthModal('GOOGLE')">
                    <i class="fa-brands fa-google" style="color:#EA4335;"></i> Google
                </button>
            </div>
        </div>

    </div>
</div>

<!-- 1. 아이디 / 비밀번호 찾기 모달 팝업 -->
<div id="findAccountModal" class="modal-overlay">
    <div class="modal-box">
        <button type="button" class="modal-close" onclick="closeFindModal()">&times;</button>
        <div class="modal-tabs">
            <div id="tabBtnId" class="modal-tab active" onclick="switchFindTab('id')">아이디 찾기</div>
            <div id="tabBtnPw" class="modal-tab" onclick="switchFindTab('pw')">비밀번호 찾기</div>
        </div>

        <div id="findIdForm">
            <p style="font-size:13px; color:#868e96; margin-bottom:14px;">가입 시 등록한 이름과 휴대폰 번호를 입력해 주세요.</p>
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

        <div id="findPwForm" style="display:none;">
            <p style="font-size:13px; color:#868e96; margin-bottom:14px;">가입한 아이디, 이름, 휴대폰 번호를 입력해 주세요.</p>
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
            <button type="button" class="btn-login" onclick="submitFindAccount('findPw')">비밀번호 조회하기</button>
        </div>

        <div id="findResultBox" class="result-box"></div>
    </div>
</div>

<!-- 2. 카카오 / 네이버 / 구글 OAuth 2.0 간편 로그인 연동 모달 -->
<div id="socialOAuthModal" class="modal-overlay">
    <div class="modal-box" style="max-width:420px;">
        <button type="button" class="modal-close" onclick="closeSocialOAuthModal()">&times;</button>
        
        <div id="oauthHeaderBanner" class="oauth-header-banner oauth-kakao">
            <span id="oauthProviderIcon"><i class="fa-solid fa-comment"></i></span>
            <span id="oauthProviderTitle">카카오 계정으로 간편 로그인</span>
        </div>

        <form action="LoginAction.wa" method="post">
            <input type="hidden" name="mode" value="socialLogin">
            <input type="hidden" name="provider" id="oauth_provider_input" value="KAKAO">
            <input type="hidden" name="returnUrl" value="<%= returnUrl %>">

            <div class="input-group">
                <label class="input-label" id="oauth_email_label">연동할 소셜 이메일 계정</label>
                <input type="email" name="social_email" id="oauth_email_input" class="input-field" value="jaemin@kakao.com" required>
            </div>

            <div class="input-group">
                <label class="input-label">프로필 이름 (닉네임)</label>
                <input type="text" name="social_name" id="oauth_name_input" class="input-field" value="김재민" required>
            </div>

            <div class="oauth-consent-box">
                <div style="font-weight:800; color:#212529; margin-bottom:4px;">✔ S-M-L 개인정보 제공 동의 (필수)</div>
                • 제공 항목: 이름(닉네임), 이메일 주소<br>
                • 최초 연동 시 별도 절차 없이 S-M-L 서포터 회원으로 자동 가입되며, 기존 연동 계정은 즉시 로그인됩니다.
            </div>

            <button type="submit" id="oauthSubmitBtn" class="btn-login" style="margin-top:0;">
                동의하고 3초 만에 시작하기
            </button>
        </form>
    </div>
</div>

<%@ include file="wadiz_footer.jsp" %>

<script>
window.addEventListener('DOMContentLoaded', () => {
    const savedId = localStorage.getItem('sml_saved_userid');
    if (savedId) {
        document.getElementById('login_id').value = savedId;
        document.getElementById('rememberIdChk').checked = true;
    }
});

function handleLoginSubmit() {
    const idVal = document.getElementById('login_id').value.trim();
    const remember = document.getElementById('rememberIdChk').checked;
    if (remember && idVal) {
        localStorage.setItem('sml_saved_userid', idVal);
    } else {
        localStorage.removeItem('sml_saved_userid');
    }
}

// 카카오 / 네이버 / 구글 OAuth 2.0 인증 모달 열기
function openSocialOAuthModal(provider) {
    const modal = document.getElementById('socialOAuthModal');
    const banner = document.getElementById('oauthHeaderBanner');
    const icon = document.getElementById('oauthProviderIcon');
    const title = document.getElementById('oauthProviderTitle');
    const providerInput = document.getElementById('oauth_provider_input');
    const emailInput = document.getElementById('oauth_email_input');
    const submitBtn = document.getElementById('oauthSubmitBtn');

    providerInput.value = provider;
    banner.className = 'oauth-header-banner';

    if (provider === 'KAKAO') {
        banner.classList.add('oauth-kakao');
        icon.innerHTML = '<i class="fa-solid fa-comment"></i>';
        title.textContent = '카카오 계정으로 간편 로그인';
        emailInput.value = 'jaemin@kakao.com';
        submitBtn.style.background = '#FEE500';
        submitBtn.style.color = '#191919';
    } else if (provider === 'NAVER') {
        banner.classList.add('oauth-naver');
        icon.innerHTML = '<strong style="font-family:Arial;">N</strong>';
        title.textContent = '네이버 아이디로 간편 로그인';
        emailInput.value = 'jaemin@naver.com';
        submitBtn.style.background = '#03C75A';
        submitBtn.style.color = '#ffffff';
    } else if (provider === 'GOOGLE') {
        banner.classList.add('oauth-google');
        icon.innerHTML = '<i class="fa-brands fa-google" style="color:#EA4335;"></i>';
        title.textContent = 'Google 계정으로 간편 로그인';
        emailInput.value = 'jaemin1303105@gmail.com';
        submitBtn.style.background = '#4285F4';
        submitBtn.style.color = '#ffffff';
    }

    modal.classList.add('active');
}

function closeSocialOAuthModal() {
    document.getElementById('socialOAuthModal').classList.remove('active');
}

function openFindModal(mode) {
    document.getElementById('findAccountModal').classList.add('active');
    switchFindTab(mode);
}

function closeFindModal() {
    document.getElementById('findAccountModal').classList.remove('active');
    document.getElementById('findResultBox').style.display = 'none';
}

function switchFindTab(mode) {
    document.getElementById('findResultBox').style.display = 'none';
    if (mode === 'id') {
        document.getElementById('tabBtnId').classList.add('active');
        document.getElementById('tabBtnPw').classList.remove('active');
        document.getElementById('findIdForm').style.display = 'block';
        document.getElementById('findPwForm').style.display = 'none';
    } else {
        document.getElementById('tabBtnPw').classList.add('active');
        document.getElementById('tabBtnId').classList.remove('active');
        document.getElementById('findPwForm').style.display = 'block';
        document.getElementById('findIdForm').style.display = 'none';
    }
}

function submitFindAccount(mode) {
    const params = new URLSearchParams();
    params.append('mode', mode);

    if (mode === 'findId') {
        params.append('name', document.getElementById('find_id_name').value.trim());
        params.append('phone', document.getElementById('find_id_phone').value.trim());
    } else {
        params.append('userId', document.getElementById('find_pw_userid').value.trim());
        params.append('name', document.getElementById('find_pw_name').value.trim());
        params.append('phone', document.getElementById('find_pw_phone').value.trim());
    }

    fetch('LoginAction.wa', {
        method: 'POST',
        headers: { 'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8' },
        body: params.toString()
    })
    .then(r => r.text())
    .then(msg => {
        const box = document.getElementById('findResultBox');
        box.style.display = 'block';
        box.innerHTML = msg;
    });
}
</script>
</body>
</html>