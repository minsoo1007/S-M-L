// ★ 여기에 본인 개발자 콘솔의 키 3개를 입력하세요 ★
const KAKAO_JS_KEY     = 'b8966242504109a94c678a87925eab54';
const NAVER_CLIENT_ID  = 'Ogh_l2YqBsR9pwCeYIhE';
const GOOGLE_CLIENT_ID = '900679238035-jr9phlvht5j717h233nnn7ungps52cnf.apps.googleusercontent.com';

let naverLoginInstance = null;

window.addEventListener('DOMContentLoaded', () => {
    // 1. 저장된 아이디 복원
    const savedId = localStorage.getItem('sml_saved_userid');
    if (savedId) {
        document.getElementById('login_id').value = savedId;
        document.getElementById('rememberIdChk').checked = true;
    }

    // 2. 네이버 로그인 SDK 초기화 및 콜백 자동 감지
    if (window.naver && NAVER_CLIENT_ID && !NAVER_CLIENT_ID.includes('여기에')) {
        const callbackUrl = window.location.origin + window.location.pathname;
        naverLoginInstance = new naver.LoginWithNaverId({
            clientId: NAVER_CLIENT_ID,
            callbackUrl: callbackUrl,
            isPopup: false,
            loginButton: { color: 'green', type: 1, height: 40 }
        });
        naverLoginInstance.init();

        if (window.location.hash.includes('access_token')) {
            naverLoginInstance.getLoginStatus(function (status) {
                if (status) {
                    const email = naverLoginInstance.user.getEmail() || ('naver_' + naverLoginInstance.user.getId() + '@naver.com');
                    const name = naverLoginInstance.user.getName() || naverLoginInstance.user.getNickName() || '네이버서포터';
                    submitRealSocialLogin('NAVER', email, name);
                }
            });
        }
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

// 공통: 소셜 인증 성공 시 백엔드(WadizLoginAction)로 자동 로그인 전송
function submitRealSocialLogin(provider, email, name) {
    document.getElementById('real_social_provider').value = provider;
    document.getElementById('real_social_email').value = email;
    document.getElementById('real_social_name').value = name || (provider + '회원');
    document.getElementById('realSocialLoginForm').submit();
}

// 1. 카카오 로그인 (매번 로그인 팝업 강제 표시)
function loginWithKakao() {
    if (!window.Kakao) { alert('카카오 SDK를 불러오지 못했습니다.'); return; }
    if (!KAKAO_JS_KEY || KAKAO_JS_KEY.includes('여기에')) { alert('카카오 JavaScript 키를 먼저 입력해 주세요.'); return; }
    if (!Kakao.isInitialized()) Kakao.init(KAKAO_JS_KEY);

    Kakao.Auth.loginForm({
        success: function () {
            Kakao.API.request({
                url: '/v2/user/me',
                success: function (res) {
                    const acc = res.kakao_account || {};
                    const email = acc.email || ('kakao_' + res.id + '@kakao.com');
                    const name = (acc.profile && acc.profile.nickname) ? acc.profile.nickname : '카카오서포터';
                    submitRealSocialLogin('KAKAO', email, name);
                },
                fail: function (err) {
                    alert('카카오 사용자 정보 조회 실패: ' + JSON.stringify(err));
                }
            });
        },
        fail: function (err) {
            alert('카카오 로그인 실패: ' + JSON.stringify(err));
        }
    });
}

// 2. 네이버 로그인
function loginWithNaver() {
    const btn = document.querySelector('#naverIdLogin a');
    if (btn) btn.click();
    else alert('네이버 Client ID를 먼저 입력해 주세요.');
}

// 3. 구글 로그인 (Google Identity Services)
function loginWithGoogle() {
    if (!window.google || !google.accounts) {
        alert('구글 SDK를 불러오는 중입니다. 잠시 후 다시 눌러주세요.');
        return;
    }
    if (!GOOGLE_CLIENT_ID || GOOGLE_CLIENT_ID.includes('여기에')) {
        alert('구글 Client ID를 먼저 입력해 주세요.');
        return;
    }
    const tokenClient = google.accounts.oauth2.initTokenClient({
        client_id: GOOGLE_CLIENT_ID,
        scope: 'email profile',
        callback: function (tokenRes) {
            if (tokenRes && tokenRes.access_token) {
                fetch('https://www.googleapis.com/oauth2/v3/userinfo', {
                    headers: { Authorization: 'Bearer ' + tokenRes.access_token }
                })
                .then(r => r.json())
                .then(profile => {
                    submitRealSocialLogin('GOOGLE', profile.email, profile.name || '구글서포터');
                })
                .catch(() => alert('구글 프로필 정보를 가져오지 못했습니다.'));
            }
        }
    });
    tokenClient.requestAccessToken();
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
// 반응형 앱 모드(--is-app-mode) 감지 후 로그인 폼의 isMobile 값 동기화
(function () {
    function syncLoginMobileFlag() {
        var el = document.getElementById('loginIsMobile');
        if (!el) return;
        var isApp = getComputedStyle(document.documentElement)
            .getPropertyValue('--is-app-mode').trim() === '1';
        el.value = isApp ? 'true' : 'false';
    }

    window.addEventListener('DOMContentLoaded', syncLoginMobileFlag);
    window.addEventListener('resize', syncLoginMobileFlag);
    document.addEventListener('submit', syncLoginMobileFlag);
    syncLoginMobileFlag();
})();