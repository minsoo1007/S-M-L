<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, java.text.NumberFormat, wadiz.product.dto.ProductDTO, wadiz.product.dao.ProductDAO" %>
<%@ page import="java.net.URLEncoder, java.nio.charset.StandardCharsets" %>
<%
    request.setCharacterEncoding("UTF-8");

    // Controller(WadizMainAction)를 거치지 않고 .jsp로 직접 접속한 경우 Main.wa로 자동 포워딩
    List<ProductDTO> productList = (List<ProductDTO>) request.getAttribute("productList");
    if (productList == null) {
        String query = request.getQueryString();
        response.sendRedirect("Main.wa" + (query != null ? "?" + query : ""));
        return;
    }

    String category = (String) request.getAttribute("category");
    String keyword = (String) request.getAttribute("keyword");
    String sort = (String) request.getAttribute("sort");
    String typeFilter = (String) request.getAttribute("typeFilter");
    String projectFilterQuery = "&amp;category=" + URLEncoder.encode(category, StandardCharsets.UTF_8)
        + "&amp;keyword=" + URLEncoder.encode(keyword, StandardCharsets.UTF_8)
        + "&amp;sort=" + URLEncoder.encode(sort, StandardCharsets.UTF_8);

    List<String> categoryList = (List<String>) request.getAttribute("categoryList");
    String rankingTime = (String) request.getAttribute("rankingTime");
    NumberFormat nf = NumberFormat.getInstance();

    // 세션 로그인 정보 및 관리자 여부 판별
    Map<String, String> loginUser = (Map<String, String>) session.getAttribute("loginUser");
    String sessionUserName = (String) session.getAttribute("user_name");
    String sessionUserId = (String) session.getAttribute("user_id");
    String sessionUserRole = (String) session.getAttribute("role");

    if (loginUser != null) {
        if (sessionUserName == null) sessionUserName = loginUser.get("name");
        if (sessionUserId == null) sessionUserId = loginUser.get("id");
        if (sessionUserRole == null) sessionUserRole = loginUser.get("role");
    }

    boolean isAdmin = "admin".equalsIgnoreCase(sessionUserId) 
                   || "ADMIN".equalsIgnoreCase(sessionUserRole) 
                   || "관리자".equals(sessionUserName);
    
    // 오픈예정(PENDING) 프로젝트 목록 조회 (히어로 슬라이더에 통합)
    ProductDAO comingDao = new ProductDAO();
    List<ProductDTO> dbComingList = comingDao.getComingSoonProjects();
    if (dbComingList == null) dbComingList = new ArrayList<ProductDTO>();
%>
<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>S-M-L 스몰 미디움 라지를 이루는 네 남자의 프로젝트</title>
    <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css" />
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <link rel="stylesheet" href="wadiz_style.css?v=26">
    <style>
        /* 히어로 배너 높이 및 내부 여백 완벽 보정 */
        .hero-section {
            max-width: 1280px;
            margin: 26px auto 18px;
            padding: 0 20px;
            display: grid;
            grid-template-columns: 1fr 350px;
            gap: 24px;
            align-items: stretch;
        }
        .hero-slider-wrap {
            position: relative;
            width: 100%;
            min-height: 360px;
            height: 100%;
            overflow: hidden;
            border-radius: 16px;
            background: #181a1b;
            padding: 0 !important;
        }
        .hero-slide-item {
            position: absolute;
            inset: 0;
            width: 100%;
            height: 100%;
            opacity: 0;
            visibility: hidden;
            transition: opacity 0.45s ease-in-out, visibility 0.45s ease-in-out;
            display: flex;
            align-items: flex-end;
            padding: 36px 68px 42px;
            overflow: hidden;
            border-radius: 16px;
        }
        .hero-slide-item.active {
            opacity: 1;
            visibility: visible;
            z-index: 5;
        }
        /* 슬라이드 내부 오픈 알림 신청 버튼 */
        .btn-hero-alarm {
            margin-top: 14px;
            padding: 10px 18px;
            border-radius: 24px;
            border: 1.5px solid #00c4c4;
            background: rgba(0, 0, 0, 0.55);
            color: #fff;
            font-size: 13px;
            font-weight: 800;
            cursor: pointer;
            display: inline-flex;
            align-items: center;
            gap: 6px;
            backdrop-filter: blur(4px);
            transition: all 0.2s;
        }
        .btn-hero-alarm:hover {
            background: #00c4c4;
            color: #fff;
        }
        .btn-hero-alarm.subscribed {
            background: #00c4c4;
            border-color: #00c4c4;
            color: #fff;
        }
        .ranking-card .ranking-header {
            margin-bottom: 10px;
        }
        .ranking-time,
        .ranking-empty,
        .ranking-status {
            color: var(--text-muted);
            font-size: 12px;
        }
        .ranking-filters {
            display: inline-flex;
            gap: 2px;
            padding: 2px;
            margin-bottom: 6px;
            border: 1px solid var(--border-color);
            border-radius: 8px;
            background: var(--bg-body);
        }
        .ranking-filters button {
            padding: 3px 9px;
            min-height: 26px;
            border: 1px solid transparent;
            border-radius: 6px;
            background: transparent;
            color: var(--text-sub);
            font-size: 12px;
            font-weight: 700;
            cursor: pointer;
        }
        .ranking-filters button:hover {
            background: var(--bg-card);
        }
        .ranking-filters button[aria-pressed="true"] {
            border-color: #96f2d7;
            background: #e6fcf5;
            color: #006b63;
        }
        .ranking-filters button:focus-visible {
            outline: 2px solid #006b63;
            outline-offset: 1px;
        }
        .ranking-list {
            min-height: 270px;
        }
        .ranking-list .rank-item {
            min-height: 53px;
            padding: 6px 0;
        }
        .ranking-empty {
            padding: 22px 0;
            text-align: center;
        }
        .project-list-header,
        .project-list-header .section-title {
            flex-wrap: wrap;
        }
        .project-list-header {
            gap: 12px;
        }
        .project-type-nav {
            display: inline-flex;
            gap: 3px;
            margin-inline-start: 6px;
            padding: 3px;
            border: 1px solid var(--border-color);
            border-radius: 10px;
            background: var(--bg-card);
        }
        .project-type-nav a {
            display: flex;
            align-items: center;
            justify-content: center;
            min-width: 74px;
            min-height: 34px;
            padding: 0 12px;
            border: 1px solid transparent;
            border-radius: 7px;
            color: var(--text-sub);
            font-size: 14px;
            font-weight: 700;
            white-space: nowrap;
        }
        .project-type-nav a:hover {
            background: var(--bg-body);
            color: var(--text-main);
        }
        .project-type-nav a.active {
            border-color: #96f2d7;
            background: #e6fcf5;
            color: #006b63;
            font-weight: 800;
        }
        .project-type-nav a:focus-visible {
            outline: 2px solid #006b63;
            outline-offset: 1px;
        }
    </style>
    <link rel="stylesheet" href="css/main_detail.css?v=26">
</head>
<body>

<!-- 1. GNB 상단 헤더 -->
<header>
    <div class="gnb-top">
        <div class="gnb-left">
            <a href="Main.wa" class="logo">S-M-L</a>
        </div>

        <!-- 스마트 검색창 -->
        <form id="mainSearchForm" action="Main.wa" method="get" class="search-container" onsubmit="handleSearchSubmit()">
            <input type="hidden" name="category" value="<%= category %>">
            <input type="hidden" name="type" value="<%= typeFilter %>">
            <input type="hidden" name="sort" value="<%= sort %>">
            <input type="text" name="keyword" id="mainSearchInput" placeholder="특별한 프로젝트를 찾아보세요" value="<%= keyword %>" autocomplete="off" onfocus="openSearchDropdown()">
            <button type="submit"><i class="fa-solid fa-magnifying-glass"></i></button>

            <div id="searchDropdownLayer" class="search-dropdown-layer">
                <div class="search-drop-col-title">
                    <span>🕒 최근 검색어</span>
                    <span onclick="clearAllRecentKeywords(event)" style="font-size:11px; color:#868e96; cursor:pointer; font-weight:700;">전체삭제</span>
                </div>
                <div id="recentKeywordListBox" class="recent-kw-list"></div>
            </div>
        </form>

        <div class="user-menu">
            <a href="Maker.wa" class="btn-maker">+ 프로젝트 만들기</a>
            <a href="Support.wa" class="btn-header">고객센터 🎧</a>
            <a href="Wish.wa" class="btn-wishlist">찜 목록 💖</a>
            <a href="Cart.wa" class="btn-wishlist">장바구니 🛒</a>
            <%@ include file="wadiz_notify.jsp" %>
            <% if (isAdmin) { %>
                <a href="Admin.wa" class="btn-admin"><i class="fa-solid fa-gear"></i> 관리자</a>
            <% } %>

            <% if (sessionUserName == null) { %>
                <a href="Login.wa" class="btn-admin">로그인</a>
            <% } else { %>
                <a href="MyPage.wa" class="btn-admin">
                    <i class="fa-regular fa-circle-user"></i> <%= sessionUserName %>님
                </a>
                <a href="Logout.wa" class="btn-admin" style="color:#e03131;">로그아웃</a>
            <% } %>
        </div>
    </div>
</header>

<!-- =======================================================================
     2. 상단 히어로 슬라이더 배너 (영상 + 오픈예정 기대작 + 기획전 통합) & 실시간 랭킹
     ======================================================================= -->
<div class="hero-section">
    <div class="hero-banner hero-slider-wrap" id="heroSliderWrap" onmouseenter="stopHeroAutoplay()" onmouseleave="startHeroAutoplay()">
        
        <% int slideIdx = 0; %>

        <!-- [슬라이드 1] 오리지널 기획전 (비디오 배경) -->
        <div class="hero-slide-item active" data-index="<%= slideIdx++ %>">
            <video class="hero-bg-video" autoplay muted loop playsinline>
                <source src="wadiz_youtube.mp4" type="video/mp4">
            </video>
            <div class="hero-overlay"></div>
            <div class="hero-banner-content">
                <span class="hero-banner-tag">S-M-L 오리지널 기획전</span>
                <h2>세상에 없던 새로움,<br>지금 펀딩에 참여해 보세요</h2>
                <p>서포터들의 지지로 완성되는 메이커들의 혁신적인 프로젝트</p>
            </div>
            <div class="banner-counter">진행 중인 펀딩 <strong><%= productList.size() %></strong>건</div>
        </div>

        <!-- [슬라이드 2~N] 메이커 스튜디오 신규 신청(PENDING) 오픈예정 프로젝트 자동 연동 -->
        <% 
            int comingSlideCount = 0;
            for (ProductDTO cp : dbComingList) {
                if (comingSlideCount >= 3) break;
                comingSlideCount++;
                int baseWaiters = 150 + (cp.getId() % 450);
        %>
        <div class="hero-slide-item" data-index="<%= slideIdx++ %>">
            <div style="position:absolute; inset:0; background:url('<%= cp.getThumbnailUrl() %>') center/cover no-repeat;"></div>
            <div class="hero-overlay" style="background:linear-gradient(to top, rgba(0,0,0,0.82), rgba(0,0,0,0.35));"></div>
            <div class="hero-banner-content">
                <span class="hero-banner-tag" style="background:#0ca678; color:#fff;">
                    ⏰ COMING SOON · 오픈예정 기대작 (<%= cp.getCategory() %>)
                </span>
                <h2><%= cp.getTitle() %></h2>
                <p><%= (cp.getCoreMessage() != null && !cp.getCoreMessage().isEmpty()) ? cp.getCoreMessage() : cp.getMaker() + " · 목표 금액 " + nf.format(cp.getTargetAmount()) + "원 달성 도전 프로젝트" %></p>
                <button type="button" class="btn-hero-alarm btn-coming-alarm" id="alarmBtn_<%= cp.getId() %>" data-base="<%= baseWaiters %>" onclick="toggleComingSoonAlarm(<%= cp.getId() %>, '<%= cp.getTitle().replace("'", "\\'") %>')">
                    🔔 오픈 알림 신청 (<span id="alarmCnt_<%= cp.getId() %>"><%= nf.format(baseWaiters) %></span>명 대기중)
                </button>
            </div>
            <div class="banner-counter">메이커 <strong><%= cp.getMaker() %></strong></div>
        </div>
        <% } %>

        <!-- 만약 DB의 PENDING 프로젝트가 3개 미만이면 기본 오픈예정 기대작 슬라이드로 채움 -->
        <% if (comingSlideCount < 1) { comingSlideCount++; %>
        <div class="hero-slide-item" data-index="<%= slideIdx++ %>">
            <div style="position:absolute; inset:0; background:url('https://images.unsplash.com/photo-1505740420928-5e560c06d30e?auto=format&fit=crop&w=1200&q=80') center/cover no-repeat;"></div>
            <div class="hero-overlay" style="background:linear-gradient(to top, rgba(0,0,0,0.82), rgba(0,0,0,0.3));"></div>
            <div class="hero-banner-content">
                <span class="hero-banner-tag" style="background:#0ca678; color:#fff;">⏰ COMING SOON · 11/25(수) 14:00 오픈예정</span>
                <h2>노이즈캔슬링 99.4%<br>하이엔드 스튜디오 무선 헤드폰 Pro</h2>
                <p>사운드랩스 코리아 · 오픈 72시간 한정 최대 55% 슈퍼얼리버드 혜택</p>
                <button type="button" class="btn-hero-alarm btn-coming-alarm" id="alarmBtn_101" data-base="1842" onclick="toggleComingSoonAlarm(101, '하이엔드 스튜디오 무선 헤드폰 Pro')">
                    🔔 오픈 알림 신청 (<span id="alarmCnt_101">1,842</span>명 대기중)
                </button>
            </div>
            <div class="banner-counter">오픈예정 기대작 <strong>TOP 1</strong></div>
        </div>
        <% } %>

        <% if (comingSlideCount < 2) { comingSlideCount++; %>
        <div class="hero-slide-item" data-index="<%= slideIdx++ %>">
            <div style="position:absolute; inset:0; background:url('https://images.unsplash.com/photo-1523275335684-37898b6baf30?auto=format&fit=crop&w=1200&q=80') center/cover no-repeat;"></div>
            <div class="hero-overlay" style="background:linear-gradient(to top, rgba(0,0,0,0.82), rgba(0,0,0,0.3));"></div>
            <div class="hero-banner-content">
                <span class="hero-banner-tag" style="background:#0ca678; color:#fff;">⏰ COMING SOON · 11/28(토) 11:00 오픈예정</span>
                <h2>항공 티타늄과 사파이어 글래스,<br>평생 쓰는 미니멀 오토매틱 워치</h2>
                <p>노르딕 타임피스 · 알림 신청 후 본 펀딩 참여 시 전용 가죽 스트랩 증정</p>
                <button type="button" class="btn-hero-alarm btn-coming-alarm" id="alarmBtn_102" data-base="964" onclick="toggleComingSoonAlarm(102, '티타늄 미니멀 오토매틱 워치')">
                    🔔 오픈 알림 신청 (<span id="alarmCnt_102">964</span>명 대기중)
                </button>
            </div>
            <div class="banner-counter">오픈예정 기대작 <strong>TOP 2</strong></div>
        </div>
        <% } %>

        <% if (comingSlideCount < 3) { comingSlideCount++; %>
        <div class="hero-slide-item" data-index="<%= slideIdx++ %>">
            <div style="position:absolute; inset:0; background:url('https://images.unsplash.com/photo-1514432324607-a09d9b4aefdd?auto=format&fit=crop&w=1200&q=80') center/cover no-repeat;"></div>
            <div class="hero-overlay" style="background:linear-gradient(to top, rgba(0,0,0,0.82), rgba(0,0,0,0.3));"></div>
            <div class="hero-banner-content">
                <span class="hero-banner-tag" style="background:#0ca678; color:#fff;">⏰ COMING SOON · 12/01(화) 17:00 오픈예정</span>
                <h2>집에서 3초 만에 내려 마시는<br>스페셜티 콜드브루 기프트 에디션</h2>
                <p>제주 브루어리 · 연말 홈파티 & 크리스마스 선물 전용 한정 패키지</p>
                <button type="button" class="btn-hero-alarm btn-coming-alarm" id="alarmBtn_103" data-base="2315" onclick="toggleComingSoonAlarm(103, '스페셜티 콜드브루 기프트 에디션')">
                    🔔 오픈 알림 신청 (<span id="alarmCnt_103">2,315</span>명 대기중)
                </button>
            </div>
            <div class="banner-counter">오픈예정 기대작 <strong>TOP 3</strong></div>
        </div>
        <% } %>

        <!-- [슬라이드 5] 연말 홈파티 스페셜 기획전 -->
        <div class="hero-slide-item" data-index="<%= slideIdx++ %>">
            <div style="position:absolute; inset:0; background:url('https://images.unsplash.com/photo-1511795409834-ef04bbd61622?auto=format&fit=crop&w=1200&q=80') center/cover no-repeat;"></div>
            <div class="hero-overlay" style="background:rgba(0,0,0,0.55);"></div>
            <div class="hero-banner-content">
                <span class="hero-banner-tag" style="background:#ff6b6b; color:#fff;">🎄 WINTER SPECIAL</span>
                <h2>따뜻한 연말을 완성하는<br>홈파티 리워드 단독 특가전</h2>
                <p>소중한 사람을 위한 펀딩 아이템을 지금 만나보세요</p>
            </div>
            <div class="banner-counter">단독 기획전 <strong>UP TO 50%</strong></div>
        </div>

        <!-- [슬라이드 6] 스마트 가전 & 테크 프리오더 -->
        <div class="hero-slide-item" data-index="<%= slideIdx++ %>">
            <div style="position:absolute; inset:0; background:url('https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=1200&q=80') center/cover no-repeat;"></div>
            <div class="hero-overlay" style="background:rgba(0,0,0,0.6);"></div>
            <div class="hero-banner-content">
                <span class="hero-banner-tag" style="background:#339af0; color:#fff;">⚡ TECH & IoT</span>
                <h2>일상을 바꿀 스마트 가전<br>가장 먼저 경험하는 테크 프리오더</h2>
                <p>혁신적인 기술력을 담은 아이디어를 만나보세요</p>
            </div>
            <a href="Main.wa?category=생활가전" class="banner-counter" style="text-decoration:none; color:#fff;">생활가전 보러가기 →</a>
        </div>

        <!-- [슬라이드 7] 메이커 도전 프로모션 -->
        <div class="hero-slide-item" data-index="<%= slideIdx++ %>">
            <div style="position:absolute; inset:0; background:url('https://images.unsplash.com/photo-1522071820081-009f0129c71c?auto=format&fit=crop&w=1200&q=80') center/cover no-repeat;"></div>
            <div class="hero-overlay" style="background:rgba(21,94,117,0.75);"></div>
            <div class="hero-banner-content">
                <span class="hero-banner-tag" style="background:#fff; color:#00c4c4;">🛠️ MAKER STUDIO</span>
                <h2>나만의 아이디어를 세상에,<br>지금 메이커로 도전하세요</h2>
                <p>S-M-L이 서포터 모집부터 펀딩 성공까지 함께합니다</p>
            </div>
            <a href="Maker.wa" class="banner-counter" style="text-decoration:none; color:#fff; background:rgba(0,0,0,0.4); border:1px solid rgba(255,255,255,0.3); cursor:pointer;">
                프로젝트 신청하기 →
            </a>
        </div>

        <!-- 좌우 화살표 버튼 -->
        <button type="button" class="hero-arrow-btn hero-prev-btn" onclick="moveHeroSlide(-1)"><i class="fa-solid fa-chevron-left"></i></button>
        <button type="button" class="hero-arrow-btn hero-next-btn" onclick="moveHeroSlide(1)"><i class="fa-solid fa-chevron-right"></i></button>

        <!-- 하단 닷 인디케이터 (슬라이드 개수만큼 자동 생성) -->
        <div class="hero-dots-box">
            <% for (int d = 0; d < slideIdx; d++) { %>
                <span class="hero-dot <%= d == 0 ? "active" : "" %>" onclick="currentHeroSlide(<%= d %>)"></span>
            <% } %>
        </div>
    </div>

    <!-- 우측 실시간 랭킹 카드 -->
    <div id="projectRanking" class="ranking-card" data-refresh-seconds="<%= request.getAttribute("rankingRefreshSeconds") %>">
        <div class="ranking-header">
            <h3>실시간 랭킹 <span class="live-badge">LIVE</span></h3>
            <div class="ranking-header-right">
                <span class="ranking-time"><%= rankingTime.isEmpty() ? "" : rankingTime + " 기준" %></span>
                <button type="button" id="btnRefreshRanking" class="btn-ranking-refresh"
                        onclick="refreshRealtimeRanking()" title="실시간 랭킹 새로고침" aria-label="실시간 랭킹 새로고침">
                    <i class="fa-solid fa-rotate-right" id="rankingRefreshIcon" style="font-size:11px;"></i>
                </button>
            </div>
        </div>
        <div class="ranking-filters" role="group" aria-label="랭킹 기준">
            <button type="button" data-metric="views" aria-controls="rankingList" aria-pressed="true">조회수</button>
            <button type="button" data-metric="rate" aria-controls="rankingList" aria-pressed="false">달성률</button>
        </div>
        <p class="ranking-status" role="status" hidden></p>
        <div id="rankingList" class="ranking-list">
            <jsp:include page="/wadiz_ranking_list.jsp" />
        </div>
    </div>
</div>

<!-- =======================================================================
     3. 퀵 카테고리 바 (전체, 생활가전, 디저트·간식 등)
     ======================================================================= -->
<div class="quick-category-wrap" style="background: transparent !important; border: none !important; padding: 10px 0 6px; margin-bottom: 6px;">
    <div class="quick-category" style="max-width: 1280px; justify-content: center;">
        <a href="Main.wa?category=ALL&type=<%= typeFilter %>&sort=<%= sort %>" class="qc-item <%= "ALL".equals(category) ? "active" : "" %>">
            <div class="qc-icon" style="background: #fff; box-shadow: 0 2px 8px rgba(0,0,0,0.04);"><i class="fa-solid fa-border-all"></i></div>
            <span>전체</span>
        </a>
        <% 
            String[] icons = {"fa-shirt", "fa-mobile-screen", "fa-couch", "fa-utensils", "fa-wand-magic-sparkles", "fa-book", "fa-paw"};
            int iconIdx = 0;
            for (String c : categoryList) { 
                String currentIcon = icons[iconIdx % icons.length];
                iconIdx++;
        %>
            <a href="Main.wa?category=<%= c %>&type=<%= typeFilter %>&sort=<%= sort %>" class="qc-item <%= c.equals(category) ? "active" : "" %>">
                <div class="qc-icon" style="background: #fff; box-shadow: 0 2px 8px rgba(0,0,0,0.04);"><i class="fa-solid <%= currentIcon %>"></i></div>
                <span><%= c %></span>
            </a>
        <% } %>
    </div>
</div>

<!-- =======================================================================
     4. 프로젝트 리스트 그리드 & 하단 배너 컨테이너
     ======================================================================= -->
<div class="container">
    <div class="section-header project-list-header">
        <div class="section-title">
            <span>프로젝트 둘러보기</span>
            <span id="projectCount" class="section-count" aria-live="polite"><%= productList.size() %></span>
            <nav id="projectTypeNav" class="project-type-nav" aria-label="프로젝트 유형">
                <a href="Main.wa?type=REWARD<%= projectFilterQuery %>" class="<%= "REWARD".equals(typeFilter) ? "active" : "" %>" aria-current="<%= "REWARD".equals(typeFilter) %>">펀딩+</a>
                <a href="Main.wa?type=PREORDER<%= projectFilterQuery %>" class="<%= "PREORDER".equals(typeFilter) ? "active" : "" %>" aria-current="<%= "PREORDER".equals(typeFilter) %>">프리오더</a>
            </nav>
        </div>
        
        <form id="sortForm" action="Main.wa" method="get">
            <input type="hidden" name="category" value="<%= category %>">
            <input type="hidden" name="type" value="<%= typeFilter %>">
            <input type="hidden" name="keyword" value="<%= keyword %>">
            <select name="sort" class="sort-select" aria-label="프로젝트 정렬">
                <option value="amount" <%= "amount".equals(sort) ? "selected" : "" %>>추천순 / 펀딩액순</option>
                <option value="rate" <%= "rate".equals(sort) ? "selected" : "" %>>달성률 높은순</option>
                <option value="closing" <%= "closing".equals(sort) ? "selected" : "" %>>마감 임박순</option>
                <option value="supporters" <%= "supporters".equals(sort) ? "selected" : "" %>>서포터 많은순</option>
            </select>
            <noscript><button type="submit">정렬 적용</button></noscript>
        </form>
    </div>

    <p id="projectListError" role="status" hidden>프로젝트 목록을 불러오지 못했습니다. 다시 시도해 주세요.</p>
    <jsp:include page="/wadiz_project_grid.jsp" />

    <!-- 메인 하단 메이커 도전 CTA 배너 -->
    <div class="bottom-banner-wrap">
        <div class="bottom-banner-inner">
            <div class="banner-text-group">
                <h3>지금 바로 SML에서 도전해 보세요!</h3>
                <p>프로젝트를 시작하고 메이커가 되어 보세요!</p>
            </div>
            <a href="Maker.wa" class="btn-maker-cta">
                프로젝트 만들기 <i class="fa-solid fa-chevron-right" style="font-size:12px;"></i>
            </a>
        </div>
        <img src="https://images.unsplash.com/photo-1517245386807-bb43f82c33c4?auto=format&fit=crop&w=800&q=80" class="banner-bg-img" alt="메이커 작업 배경">
    </div>
</div>

<!-- 윙 배너 (좌우측) -->
<aside class="wing-left-banner">
	<a href="Support.wa?tab=faq" style="display:block; text-decoration:none; background:linear-gradient(160deg, #102a27 0%, #173d38 100%); color:#fff; border-radius:16px; padding:18px 14px; text-align:center; margin-bottom:12px; box-shadow:0 4px 14px rgba(16,42,39,0.18); transition:transform 0.2s;"
	   onmouseover="this.style.transform='translateY(-2px)'" onmouseout="this.style.transform='none'">
	    <span style="display:inline-block; background:rgba(0,196,196,0.22); color:#4df0e8; border:1px solid rgba(0,196,196,0.45); font-size:10px; font-weight:800; padding:3px 9px; border-radius:20px; letter-spacing:0.5px; margin-bottom:10px;">
	        SAFE FUNDING
	    </span>
	    <div style="font-size:24px; margin-bottom:8px;">🛡️</div>
	    <div style="font-size:13.5px; font-weight:900; line-height:1.4; margin-bottom:6px; word-break:keep-all;">
	        S-M-L 100%<br>안심 펀딩 보증
	    </div>
	    <div style="font-size:11px; color:#a3e4d7; font-weight:700; line-height:1.4;">
	        미달성·지연 시<br>전액 환불 안내 →
	    </div>
	</a>
    <a href="Maker.wa" class="wing-promo-card">
        <div style="font-size:20px; margin-bottom:4px;">🛠️</div>
        <div style="font-size:12.5px; font-weight:800; color:#212529; line-height:1.35; margin-bottom:4px;">
            나만의 아이디어<br>펀딩 오픈하기
        </div>
        <div style="font-size:11px; color:#00c4c4; font-weight:800;">메이커 스튜디오 →</div>
    </a>
</aside>

<aside class="wing-right-dock">
    <div class="wing-dock-title">
        👀 최근 본 프로젝트 <span id="wingRecentCount" style="color:#00c4c4;">0</span>
    </div>
    <div id="wingRecentList" class="wing-recent-thumbs"></div>
    <div class="wing-quick-links">
        <a href="Wish.wa" class="wing-quick-btn">💖 찜한 목록</a>
        <a href="Cart.wa" class="wing-quick-btn">🛒 장바구니</a>
        <a href="Support.wa" class="wing-quick-btn">🎧 고객센터</a>
        <a href="MyPage.wa" class="wing-quick-btn">👤 마이페이지</a>
        <button type="button" class="wing-quick-btn" style="background:#212529; color:#fff; border-color:#212529;" onclick="window.scrollTo({top:0, behavior:'smooth'})">
            ▲ 맨 위로
        </button>
    </div>
</aside>

<!-- 오픈 알림 신청 토스트 안내창 -->
<div id="comingSoonToast" class="coming-toast-popup"></div>

<%@ include file="wadiz_footer.jsp" %>

<script>
const RECENT_KW_KEY = 'sml_recent_keywords';
const ALARM_STORAGE_KEY = 'sml_coming_soon_alarms';

const projectTypeNav = document.getElementById('projectTypeNav');
const projectSortForm = document.getElementById('sortForm');
const projectSort = projectSortForm.elements.namedItem('sort');
const projectSortType = projectSortForm.elements.namedItem('type');
const projectListError = document.getElementById('projectListError');
let appliedProjectSort = projectSort.value;
let pendingProjectRequest;

projectTypeNav.addEventListener('click', (event) => {
    const link = event.target.closest('a');
    if (!link || event.button !== 0 || event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) {
        return;
    }

    event.preventDefault();
    const pageUrl = new URL(link.href);
    pageUrl.searchParams.set('sort', projectSort.value);
    updateProjectList(pageUrl);
});

projectSort.addEventListener('change', () => projectSortForm.requestSubmit());
projectSortForm.addEventListener('submit', (event) => {
    event.preventDefault();
    const pageUrl = new URL(projectSortForm.action);
    const filters = new URLSearchParams(new FormData(projectSortForm));
    if (pendingProjectRequest) {
        filters.set('type', pendingProjectRequest.type);
    }
    pageUrl.search = filters.toString();
    updateProjectList(pageUrl);
});

async function updateProjectList(pageUrl) {
    const type = pageUrl.searchParams.get('type');
    const sort = pageUrl.searchParams.get('sort');
    pendingProjectRequest?.controller.abort();
    pendingProjectRequest = undefined;
    projectListError.hidden = true;
    if (type === projectSortType.value && sort === appliedProjectSort) {
        return;
    }

    const controller = new AbortController();
    pendingProjectRequest = { controller, type };
    const listUrl = new URL(pageUrl);
    listUrl.searchParams.set('partial', 'projects');

    try {
        const response = await fetch(listUrl, { signal: controller.signal });
        if (!response.ok) {
            throw new Error('Project list request failed');
        }

        const template = document.createElement('template');
        template.innerHTML = await response.text();
        if (controller.signal.aborted) {
            return;
        }

        const grid = template.content.firstElementChild;
        if (!grid?.matches('#projectGrid[data-count]')) {
            throw new Error('Project list response is missing the grid');
        }

        document.getElementById('projectGrid').replaceWith(grid);
        document.getElementById('projectCount').textContent = grid.dataset.count;
        projectTypeNav.querySelectorAll('a').forEach((tab) => {
            const tabUrl = new URL(tab.href);
            const isActive = tabUrl.searchParams.get('type') === type;
            tab.classList.toggle('active', isActive);
            tab.setAttribute('aria-current', isActive);
            tabUrl.searchParams.set('sort', sort);
            tab.href = tabUrl.href;
        });

        document.querySelector('#mainSearchForm input[name="type"]').value = type;
        document.querySelector('#mainSearchForm input[name="sort"]').value = sort;
        projectSortType.value = type;
        appliedProjectSort = sort;
        document.querySelectorAll('.quick-category a.qc-item').forEach((item) => {
            const categoryUrl = new URL(item.href);
            categoryUrl.searchParams.set('type', type);
            categoryUrl.searchParams.set('sort', sort);
            item.href = categoryUrl.href;
        });
        history.replaceState(history.state, '', pageUrl);
    } catch (error) {
        if (!controller.signal.aborted) {
            projectSort.value = appliedProjectSort;
            projectListError.hidden = false;
        }
    } finally {
        if (pendingProjectRequest?.controller === controller) {
            pendingProjectRequest = undefined;
        }
    }
}

window.addEventListener('DOMContentLoaded', () => {
    const currentKw = "<%= keyword != null ? keyword.replace("\"", "\\\"").trim() : "" %>";
    if (currentKw) {
        saveRecentKeyword(currentKw);
    }
    renderRecentKeywords();
    initComingSoonAlarms();
    startHeroAutoplay();

    const listBox = document.getElementById('wingRecentList');
    const countEl = document.getElementById('wingRecentCount');
    if (listBox) {
        let recent = [];
        try {
            recent = JSON.parse(localStorage.getItem('sml_recent_projects') || '[]');
        } catch (e) {}
        countEl.textContent = recent.length;
        if (recent.length === 0) {
            listBox.innerHTML = '<div style="font-size:11px; color:#adb5bd; text-align:center; padding:14px 0;">최근 본 상품이<br>없습니다</div>';
        } else {
            listBox.innerHTML = recent.slice(0, 3).map(item => `
                <a href="Detail.wa?id=\${item.id}" class="wing-thumb-item" title="\${item.title}">
                    <img src="\${item.thumb}" onerror="this.src='https://placehold.co/100x80/f1f3f5/adb5bd?text=S-M-L';">
                </a>
            `).join('');
        }
    }
});

// 스마트 검색창 로직
function openSearchDropdown() {
    renderRecentKeywords();
    const layer = document.getElementById('searchDropdownLayer');
    if (layer) layer.classList.add('active');
}

document.addEventListener('click', (e) => {
    const form = document.getElementById('mainSearchForm');
    const layer = document.getElementById('searchDropdownLayer');
    if (form && layer && !form.contains(e.target)) {
        layer.classList.remove('active');
    }
});

function getRecentKeywords() {
    try {
        return JSON.parse(localStorage.getItem(RECENT_KW_KEY) || '[]');
    } catch (e) {
        return [];
    }
}

function saveRecentKeyword(kw) {
    if (!kw) return;
    let list = getRecentKeywords().filter(item => item !== kw);
    list.unshift(kw);
    if (list.length > 6) list = list.slice(0, 6);
    localStorage.setItem(RECENT_KW_KEY, JSON.stringify(list));
}

function renderRecentKeywords() {
    const box = document.getElementById('recentKeywordListBox');
    if (!box) return;
    const list = getRecentKeywords();
    if (list.length === 0) {
        box.innerHTML = '<div style="font-size:12px; color:#adb5bd; padding:24px 0; text-align:center;">최근 검색 내역이 없습니다.</div>';
        return;
    }
    box.innerHTML = list.map(kw => `
        <div class="recent-kw-item">
            <span class="recent-kw-text" onclick="quickSearchByKeyword('\${kw.replace(/'/g, "\\'")}')">🔍 \${kw}</span>
            <span class="recent-kw-del" onclick="deleteOneRecentKeyword(event, '\${kw.replace(/'/g, "\\'")}')" title="삭제">&times;</span>
        </div>
    `).join('');
}

function deleteOneRecentKeyword(e, kw) {
    e.stopPropagation();
    const list = getRecentKeywords().filter(item => item !== kw);
    localStorage.setItem(RECENT_KW_KEY, JSON.stringify(list));
    renderRecentKeywords();
}

function clearAllRecentKeywords(e) {
    e.stopPropagation();
    localStorage.removeItem(RECENT_KW_KEY);
    renderRecentKeywords();
}

function quickSearchByKeyword(kw) {
    saveRecentKeyword(kw);
    const inp = document.getElementById('mainSearchInput');
    inp.value = kw;
    document.getElementById('mainSearchForm').submit();
}

function handleSearchSubmit() {
    const val = document.getElementById('mainSearchInput').value.trim();
    if (val) saveRecentKeyword(val);
}

// 오픈예정 알림 로직 (슬라이더 내부 버튼과 완벽 연동)
function getSubscribedAlarms() {
    try {
        return JSON.parse(localStorage.getItem(ALARM_STORAGE_KEY) || '[]');
    } catch (e) {
        return [];
    }
}

function initComingSoonAlarms() {
    const subs = getSubscribedAlarms();
    document.querySelectorAll('.btn-coming-alarm').forEach(btn => {
        const id = parseInt(btn.id.replace('alarmBtn_', ''), 10);
        const base = parseInt(btn.getAttribute('data-base'), 10);
        if (subs.includes(id)) {
            btn.classList.add('subscribed');
            btn.innerHTML = '✔ 오픈 알림 신청 완료 (' + (base + 1).toLocaleString() + '명 대기중)';
        }
    });
}

function toggleComingSoonAlarm(id, title) {
    let subs = getSubscribedAlarms();
    const btn = document.getElementById('alarmBtn_' + id);
    const base = parseInt(btn.getAttribute('data-base'), 10);

    if (subs.includes(id)) {
        subs = subs.filter(x => x !== id);
        btn.classList.remove('subscribed');
        btn.innerHTML = '🔔 오픈 알림 신청 (' + base.toLocaleString() + '명 대기중)';
        showComingToast('알림 신청이 취소되었습니다.');
    } else {
        subs.push(id);
        btn.classList.add('subscribed');
        btn.innerHTML = '✔ 오픈 알림 신청 완료 (' + (base + 1).toLocaleString() + '명 대기중)';
        showComingToast('🔔 [' + title + '] 오픈 알림 신청이 완료되었습니다!');
    }
    localStorage.setItem(ALARM_STORAGE_KEY, JSON.stringify(subs));
}

let comingToastTimer = null;
function showComingToast(msg) {
    const toast = document.getElementById('comingSoonToast');
    if (!toast) return;
    toast.textContent = msg;
    toast.classList.add('show');
    if (comingToastTimer) clearTimeout(comingToastTimer);
    comingToastTimer = setTimeout(() => {
        toast.classList.remove('show');
    }, 2800);
}

function toggleWish(event, btn, productId) {
    event.stopPropagation();
    event.preventDefault();
    
    btn.classList.toggle('active');
    const icon = btn.querySelector('i');
    if (btn.classList.contains('active')) {
        icon.className = 'fa-solid fa-heart';
    } else {
        icon.className = 'fa-regular fa-heart';
    }

    fetch('Wish.wa?mode=toggle&ajax=1&product_id=' + productId, {
        method: 'POST'
    })
    .then(response => response.text())
    .then(data => console.log("찜 DB 동기화 성공:", data))
    .catch(error => console.error("찜 DB 동기화 에러:", error));
}

// =========================================================================
// 메인 히어로 배너 슬라이더 제어 스크립트 (2초 자동 전환 + 마우스 호버 시 일시정지)
// =========================================================================
let currentHeroIdx = 0;
const heroSlides = document.querySelectorAll('.hero-slide-item');
const heroDots = document.querySelectorAll('.hero-dot');
let heroAutoplayTimer = null;

function showHeroSlide(idx) {
    if (!heroSlides.length) return;
    if (idx >= heroSlides.length) currentHeroIdx = 0;
    else if (idx < 0) currentHeroIdx = heroSlides.length - 1;
    else currentHeroIdx = idx;

    heroSlides.forEach((slide, i) => {
        slide.classList.toggle('active', i === currentHeroIdx);
    });
    heroDots.forEach((dot, i) => {
        dot.classList.toggle('active', i === currentHeroIdx);
    });
}

function moveHeroSlide(step) {
    showHeroSlide(currentHeroIdx + step);
    resetHeroAutoplay();
}

function currentHeroSlide(idx) {
    showHeroSlide(idx);
    resetHeroAutoplay();
}

function startHeroAutoplay() {
    if (heroAutoplayTimer) clearInterval(heroAutoplayTimer);
    heroAutoplayTimer = setInterval(() => {
        showHeroSlide(currentHeroIdx + 1);
    }, 2000);
}

function stopHeroAutoplay() {
    if (heroAutoplayTimer) clearInterval(heroAutoplayTimer);
}

function resetHeroAutoplay() {
    startHeroAutoplay();
}

async function refreshRealtimeRanking() {
    const btn = document.getElementById('btnRefreshRanking');
    const icon = document.getElementById('rankingRefreshIcon');
    const listEl = document.getElementById('rankingList');
    const timeEl = document.querySelector('#projectRanking .ranking-time');
    const activeBtn = document.querySelector('#projectRanking .ranking-filters button[aria-pressed="true"]');
    const activeMetric = activeBtn ? activeBtn.dataset.metric : 'views';

    if (btn) btn.disabled = true;
    if (icon) icon.classList.add('ranking-spinning');

    try {
        const url = new URL(window.location.href);
        url.searchParams.set('_t', Date.now());

        const res = await fetch(url.toString(), { cache: 'no-store' });
        const html = await res.text();
        const doc = new DOMParser().parseFromString(html, 'text/html');

        const newList = doc.getElementById('rankingList');
        if (newList && listEl) {
            listEl.innerHTML = newList.innerHTML;
        }

        // 기준 시간을 현재 시각(HH:mm 기준)으로 갱신
        if (timeEl) {
            const now = new Date();
            const hh = String(now.getHours()).padStart(2, '0');
            const mm = String(now.getMinutes()).padStart(2, '0');
            timeEl.textContent = hh + ':' + mm + ' 기준';
        }

        // 달성률 탭이 선택된 상태였다면 달성률 랭킹으로 다시 동기화
        if (activeMetric === 'rate') {
            const viewsBtn = document.querySelector('#projectRanking .ranking-filters button[data-metric="views"]');
            const rateBtn = document.querySelector('#projectRanking .ranking-filters button[data-metric="rate"]');
            if (viewsBtn && rateBtn) {
                viewsBtn.click();
                rateBtn.click();
            }
        }
    } catch (e) {
        console.error('실시간 랭킹 새로고침 실패:', e);
    } finally {
        setTimeout(() => {
            if (icon) icon.classList.remove('ranking-spinning');
            if (btn) btn.disabled = false;
        }, 400);
    }
}
</script>
<script src="wadiz_ranking.js?v=3" defer></script>

</body>
</html>