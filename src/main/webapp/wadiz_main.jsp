<%@ page language="java" contentType="text/html; charset=UTF-8"
	pageEncoding="UTF-8"%>
<%@ page
	import="java.util.*, java.text.NumberFormat, wadiz.product.dto.ProductDTO, wadiz.product.dao.ProductDAO"%>
<%@ page import="java.net.URLEncoder, java.nio.charset.StandardCharsets"%>
<%
request.setCharacterEncoding("UTF-8");

List<ProductDTO> productList = (List<ProductDTO>) request.getAttribute("productList");
if (productList == null) {
	String query = request.getQueryString();
	response.sendRedirect("Main.wa" + (query != null ? "?" + query : ""));
	return;
}

String category = (String) request.getAttribute("category");
String keyword = (String) request.getAttribute("keyword");
String escapedKeyword = keyword.replace("&", "&amp;").replace("<", "&lt;")
        .replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&#39;");
String sort = (String) request.getAttribute("sort");
String typeFilter = (String) request.getAttribute("typeFilter");
String projectFilterQuery = "&amp;category=" + URLEncoder.encode(category, StandardCharsets.UTF_8) + "&amp;keyword="
		+ URLEncoder.encode(keyword, StandardCharsets.UTF_8) + "&amp;sort="
		+ URLEncoder.encode(sort, StandardCharsets.UTF_8);
List<String> categoryList = (List<String>) request.getAttribute("categoryList");
String rankingTime = (String) request.getAttribute("rankingTime");
NumberFormat nf = NumberFormat.getInstance();

Map<String, String> loginUser = (Map<String, String>) session.getAttribute("loginUser");
String sessionUserName = (String) session.getAttribute("user_name");
String sessionUserId = (String) session.getAttribute("user_id");
String sessionUserRole = (String) session.getAttribute("role");

if (loginUser != null) {
	if (sessionUserName == null) sessionUserName = loginUser.get("name");
	if (sessionUserId == null) sessionUserId = loginUser.get("id");
	if (sessionUserRole == null) sessionUserRole = loginUser.get("role");
}

boolean isAdmin = "admin".equalsIgnoreCase(sessionUserId) || "ADMIN".equalsIgnoreCase(sessionUserRole)
		|| "관리자".equals(sessionUserName);

ProductDAO comingDao = new ProductDAO();
List<ProductDTO> dbComingList = comingDao.getComingSoonProjects();
if (dbComingList == null)
	dbComingList = new ArrayList<ProductDTO>();
%>
<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>S-M-L 스몰 미디움 라지를 이루는 네 남자의 프로젝트</title>
<link rel="stylesheet" as="style" crossorigin
	href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css" />
<link rel="stylesheet"
	href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
<link rel="stylesheet" href="<%= request.getContextPath() %>/css/wadiz_style.css?v=26">
<link rel="stylesheet" href="<%= request.getContextPath() %>/css/main_detail.css?v=28">
<link rel="stylesheet" href="<%= request.getContextPath() %>/css/popular_keywords.css?v=2">
<link rel="stylesheet" href="<%= request.getContextPath() %>/css/notify.css?v=1">
</head>
<body>

	<!-- 1. GNB 상단 헤더 -->
	<header>
		<div class="gnb-top main-gnb">
			<div class="gnb-left">
				<a href="Main.wa" class="logo">S-M-L</a>
			</div>

			<div class="main-search-area">
				<form id="mainSearchForm" action="Main.wa" method="post"
					class="search-container" onsubmit="handleSearchSubmit()">
					<input type="hidden" name="category" value="<%=category%>">
					<input type="hidden" name="type" value="<%=typeFilter%>">
					<input type="hidden" name="sort" value="<%=sort%>">
					<input type="text" name="keyword" id="mainSearchInput"
						placeholder="특별한 프로젝트를 찾아보세요" value="<%=escapedKeyword%>"
						autocomplete="off" onfocus="openSearchDropdown()">
					<input type="hidden" name="search" value="true">

					<button type="submit">
						<i class="fa-solid fa-magnifying-glass"></i>
					</button>

					<div id="searchDropdownLayer" class="search-dropdown-layer">
						<div class="search-drop-col-title">
							<span>🕒 최근 검색어</span>
							<span class="search-clear-all" onclick="clearAllRecentKeywords(event)">전체삭제</span>
						</div>
						<div id="recentKeywordListBox" class="recent-kw-list"></div>
					</div>
				</form>

				<div class="popular-keyword" id="popularKeywords"
					data-refresh-seconds="<%=request.getAttribute("keywordRefreshSeconds")%>">
					<button type="button" id="popularKeywordOpen" class="popular-keyword-open"
						aria-label="검색어 순위 펼치기" aria-expanded="false" aria-controls="popularKeywordPanel">
						<span id="popularKeywordRoll" class="popular-keyword-roll">
							<span class="popular-term">집계 중</span>
						</span>
						<span class="popular-keyword-chevron" aria-hidden="true"></span>
					</button>
					<section id="popularKeywordPanel" class="popular-keyword-panel" aria-label="검색어 순위" hidden>
						<div class="popular-keyword-heading">
							<strong>실시간 인기 검색어</strong><span>최근 30분마다 갱신하고 있어요.</span>
						</div>
						<div id="popularKeywordList">
							<jsp:include page="/wadiz_popular_keywords.jsp" />
						</div>
						<button type="button" id="popularKeywordClose" class="popular-keyword-close">닫기</button>
					</section>
				</div>
			</div>

			<div class="user-menu">
				<a href="Maker.wa" class="btn-maker">+ 프로젝트 만들기</a>
				<a href="Support.wa" class="btn-header">고객센터 🎧</a>
				<a href="Wish.wa" class="btn-wishlist">찜 목록 💖</a>
				<a href="Cart.wa" class="btn-wishlist">장바구니 🛒</a>
				<%@ include file="wadiz_notify.jsp"%>
				<% if (isAdmin) { %>
				<a href="Admin.wa" class="btn-admin"><i class="fa-solid fa-gear"></i> 관리자</a>
				<% } %>

				<% if (sessionUserName == null) { %>
				<a href="Login.wa" class="btn-admin">로그인</a>
				<% } else { %>
				<a href="MyPage.wa" class="btn-admin"><i class="fa-regular fa-circle-user"></i> <%=sessionUserName%>님</a>
				<a href="Logout.wa" class="btn-admin btn-logout">로그아웃</a>
				<% } %>
			</div>
		</div>
	</header>

	<!-- 2. 상단 히어로 슬라이더 배너 & 실시간 랭킹 -->
	<div class="hero-section">
		<div class="hero-banner hero-slider-wrap" id="heroSliderWrap"
			onmouseenter="stopHeroAutoplay()" onmouseleave="startHeroAutoplay()">

			<% int slideIdx = 0; %>

			<!-- [슬라이드 1] 오리지널 기획전 -->
			<div class="hero-slide-item active" data-index="<%=slideIdx++%>">
				<video class="hero-bg-video" autoplay muted loop playsinline>
					<source src="wadiz_youtube.mp4" type="video/mp4">
				</video>
				<div class="hero-overlay"></div>
				<div class="hero-banner-content">
					<span class="hero-banner-tag">S-M-L 오리지널 기획전</span>
					<h2>세상에 없던 새로움,<br>지금 펀딩에 참여해 보세요</h2>
					<p>서포터들의 지지로 완성되는 메이커들의 혁신적인 프로젝트</p>
				</div>
				<div class="banner-counter">
					진행 중인 펀딩 <strong><%=productList.size()%></strong>건
				</div>
			</div>

			<!-- [슬라이드 2~N] 오픈예정 프로젝트 연동 -->
			<%
			int comingSlideCount = 0;
			for (ProductDTO cp : dbComingList) {
				if (comingSlideCount >= 3) break;
				comingSlideCount++;
				int baseWaiters = 150 + (cp.getId() % 450);
			%>
			<div class="hero-slide-item" data-index="<%=slideIdx++%>">
				<div class="hero-slide-bg" style="background-image: url('<%=cp.getThumbnailUrl()%>');"></div>
				<div class="hero-overlay hero-overlay--coming"></div>
				<div class="hero-banner-content">
					<span class="hero-banner-tag hero-tag--coming">
						⏰ COMING SOON · 오픈예정 기대작 (<%=cp.getCategory()%>)
					</span>
					<h2><%=cp.getTitle()%></h2>
					<p><%=(cp.getCoreMessage() != null && !cp.getCoreMessage().isEmpty())
							? cp.getCoreMessage()
							: cp.getMaker() + " · 목표 금액 " + nf.format(cp.getTargetAmount()) + "원 달성 도전 프로젝트"%></p>
					<button type="button" class="btn-hero-alarm btn-coming-alarm"
						id="alarmBtn_<%=cp.getId()%>" data-base="<%=baseWaiters%>"
						onclick="toggleComingSoonAlarm(<%=cp.getId()%>, '<%=cp.getTitle().replace("'", "\\'")%>')">
						🔔 오픈 알림 신청 (<span id="alarmCnt_<%=cp.getId()%>"><%=nf.format(baseWaiters)%></span>명 대기중)
					</button>
				</div>
				<div class="banner-counter">
					메이커 <strong><%=cp.getMaker()%></strong>
				</div>
			</div>
			<% } %>

			<% if (comingSlideCount < 1) { comingSlideCount++; %>
			<div class="hero-slide-item" data-index="<%=slideIdx++%>">
				<div class="hero-slide-bg" style="background-image: url('https://images.unsplash.com/photo-1505740420928-5e560c06d30e?auto=format&amp;fit=crop&amp;w=1200&amp;q=80');"></div>
				<div class="hero-overlay hero-overlay--coming"></div>
				<div class="hero-banner-content">
					<span class="hero-banner-tag hero-tag--coming">⏰ COMING SOON · 11/25(수) 14:00 오픈예정</span>
					<h2>노이즈캔슬링 99.4%<br>하이엔드 스튜디오 무선 헤드폰 Pro</h2>
					<p>사운드랩스 코리아 · 오픈 72시간 한정 최대 55% 슈퍼얼리버드 혜택</p>
					<button type="button" class="btn-hero-alarm btn-coming-alarm"
						id="alarmBtn_101" data-base="1842"
						onclick="toggleComingSoonAlarm(101, '하이엔드 스튜디오 무선 헤드폰 Pro')">
						🔔 오픈 알림 신청 (<span id="alarmCnt_101">1,842</span>명 대기중)
					</button>
				</div>
				<div class="banner-counter">오픈예정 기대작 <strong>TOP 1</strong></div>
			</div>
			<% } %>

			<% if (comingSlideCount < 2) { comingSlideCount++; %>
			<div class="hero-slide-item" data-index="<%=slideIdx++%>">
				<div class="hero-slide-bg" style="background-image: url('https://images.unsplash.com/photo-1523275335684-37898b6baf30?auto=format&amp;fit=crop&amp;w=1200&amp;q=80');"></div>
				<div class="hero-overlay hero-overlay--coming"></div>
				<div class="hero-banner-content">
					<span class="hero-banner-tag hero-tag--coming">⏰ COMING SOON · 11/28(토) 11:00 오픈예정</span>
					<h2>항공 티타늄과 사파이어 글래스,<br>평생 쓰는 미니멀 오토매틱 워치</h2>
					<p>노르딕 타임피스 · 알림 신청 후 본 펀딩 참여 시 전용 가죽 스트랩 증정</p>
					<button type="button" class="btn-hero-alarm btn-coming-alarm"
						id="alarmBtn_102" data-base="964"
						onclick="toggleComingSoonAlarm(102, '티타늄 미니멀 오토매틱 워치')">
						🔔 오픈 알림 신청 (<span id="alarmCnt_102">964</span>명 대기중)
					</button>
				</div>
				<div class="banner-counter">오픈예정 기대작 <strong>TOP 2</strong></div>
			</div>
			<% } %>

			<% if (comingSlideCount < 3) { comingSlideCount++; %>
			<div class="hero-slide-item" data-index="<%=slideIdx++%>">
				<div class="hero-slide-bg" style="background-image: url('https://images.unsplash.com/photo-1514432324607-a09d9b4aefdd?auto=format&amp;fit=crop&amp;w=1200&amp;q=80');"></div>
				<div class="hero-overlay hero-overlay--coming"></div>
				<div class="hero-banner-content">
					<span class="hero-banner-tag hero-tag--coming">⏰ COMING SOON · 12/01(화) 17:00 오픈예정</span>
					<h2>집에서 3초 만에 내려 마시는<br>스페셜티 콜드브루 기프트 에디션</h2>
					<p>제주 브루어리 · 연말 홈파티 &amp; 크리스마스 선물 전용 한정 패키지</p>
					<button type="button" class="btn-hero-alarm btn-coming-alarm"
						id="alarmBtn_103" data-base="2315"
						onclick="toggleComingSoonAlarm(103, '스페셜티 콜드브루 기프트 에디션')">
						🔔 오픈 알림 신청 (<span id="alarmCnt_103">2,315</span>명 대기중)
					</button>
				</div>
				<div class="banner-counter">오픈예정 기대작 <strong>TOP 3</strong></div>
			</div>
			<% } %>

			<!-- [슬라이드 5] 연말 홈파티 스페셜 기획전 -->
			<div class="hero-slide-item" data-index="<%=slideIdx++%>">
				<div class="hero-slide-bg" style="background-image: url('https://images.unsplash.com/photo-1511795409834-ef04bbd61622?auto=format&amp;fit=crop&amp;w=1200&amp;q=80');"></div>
				<div class="hero-overlay hero-overlay--winter"></div>
				<div class="hero-banner-content">
					<span class="hero-banner-tag hero-tag--winter">🎄 WINTER SPECIAL</span>
					<h2>따뜻한 연말을 완성하는<br>홈파티 리워드 단독 특가전</h2>
					<p>소중한 사람을 위한 펀딩 아이템을 지금 만나보세요</p>
				</div>
				<div class="banner-counter">단독 기획전 <strong>UP TO 50%</strong></div>
			</div>

			<!-- [슬라이드 6] 스마트 가전 & 테크 프리오더 -->
			<div class="hero-slide-item" data-index="<%=slideIdx++%>">
				<div class="hero-slide-bg" style="background-image: url('https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&amp;fit=crop&amp;w=1200&amp;q=80');"></div>
				<div class="hero-overlay hero-overlay--tech"></div>
				<div class="hero-banner-content">
					<span class="hero-banner-tag hero-tag--tech">⚡ TECH &amp; IoT</span>
					<h2>일상을 바꿀 스마트 가전<br>가장 먼저 경험하는 테크 프리오더</h2>
					<p>혁신적인 기술력을 담은 아이디어를 만나보세요</p>
				</div>
				<a href="Main.wa?category=생활가전" class="banner-counter banner-counter--link">생활가전 보러가기 →</a>
			</div>

			<!-- [슬라이드 7] 메이커 도전 프로모션 -->
			<div class="hero-slide-item" data-index="<%=slideIdx++%>">
				<div class="hero-slide-bg" style="background-image: url('https://images.unsplash.com/photo-1522071820081-009f0129c71c?auto=format&amp;fit=crop&amp;w=1200&amp;q=80');"></div>
				<div class="hero-overlay hero-overlay--maker"></div>
				<div class="hero-banner-content">
					<span class="hero-banner-tag hero-tag--maker">🛠️ MAKER STUDIO</span>
					<h2>나만의 아이디어를 세상에,<br>지금 메이커로 도전하세요</h2>
					<p>S-M-L이 서포터 모집부터 펀딩 성공까지 함께합니다</p>
				</div>
				<a href="Maker.wa" class="banner-counter banner-counter--maker">프로젝트 신청하기 →</a>
			</div>

			<button type="button" class="hero-arrow-btn hero-prev-btn" onclick="moveHeroSlide(-1)">
				<i class="fa-solid fa-chevron-left"></i>
			</button>
			<button type="button" class="hero-arrow-btn hero-next-btn" onclick="moveHeroSlide(1)">
				<i class="fa-solid fa-chevron-right"></i>
			</button>

			<div class="hero-dots-box">
				<% for (int d = 0; d < slideIdx; d++) { %>
				<span class="hero-dot <%=d == 0 ? "active" : ""%>" onclick="currentHeroSlide(<%=d%>)"></span>
				<% } %>
			</div>
		</div>

		<!-- 우측 실시간 랭킹 카드 -->
		<div id="projectRanking" class="ranking-card"
			data-refresh-seconds="<%=request.getAttribute("rankingRefreshSeconds")%>">
			<div class="ranking-header">
				<h3>실시간 랭킹 <span class="live-badge">LIVE</span></h3>
				<span class="ranking-time"><%=rankingTime.isEmpty() ? "" : rankingTime + " 기준"%></span>
			</div>
			<div class="ranking-filters" role="group" aria-label="랭킹 기준">
				<button type="button" data-metric="views" aria-controls="rankingList" aria-pressed="true">조회수 (30분)</button>
				<button type="button" data-metric="rate" aria-controls="rankingList" aria-pressed="false">달성률</button>
			</div>
			<p class="ranking-status" role="status" hidden></p>
			<div id="rankingList" class="ranking-list">
				<jsp:include page="/wadiz_ranking_list.jsp" />
			</div>
		</div>
	</div>

	<!-- 3. 퀵 카테고리 바 -->
	<div class="quick-category-wrap quick-category-wrap--main">
		<div class="quick-category quick-category--main">
			<a href="Main.wa?category=ALL&type=<%=typeFilter%>&sort=<%=sort%>"
				class="qc-item <%="ALL".equals(category) ? "active" : ""%>">
				<div class="qc-icon qc-icon--main"><i class="fa-solid fa-border-all"></i></div>
				<span>전체</span>
			</a>
			<%
			String[] icons = {"fa-shirt", "fa-mobile-screen", "fa-couch", "fa-utensils", "fa-wand-magic-sparkles", "fa-book", "fa-paw"};
			int iconIdx = 0;
			for (String c : categoryList) {
				String currentIcon = icons[iconIdx % icons.length];
				iconIdx++;
			%>
			<a href="Main.wa?category=<%=c%>&type=<%=typeFilter%>&sort=<%=sort%>"
				class="qc-item <%=c.equals(category) ? "active" : ""%>">
				<div class="qc-icon qc-icon--main"><i class="fa-solid <%=currentIcon%>"></i></div>
				<span><%=c%></span>
			</a>
			<% } %>
		</div>
	</div>

	<!-- 4. 프로젝트 리스트 그리드 & 하단 배너 -->
	<div class="container">
		<div class="section-header project-list-header">
			<div class="section-title">
				<span>프로젝트 둘러보기</span>
				<span id="projectCount" class="section-count" aria-live="polite"><%=productList.size()%></span>
				<nav id="projectTypeNav" class="project-type-nav" aria-label="프로젝트 유형">
					<a href="Main.wa?type=REWARD<%=projectFilterQuery%>"
						class="<%="REWARD".equals(typeFilter) ? "active" : ""%>"
						aria-current="<%="REWARD".equals(typeFilter)%>">펀딩+</a>
					<a href="Main.wa?type=PREORDER<%=projectFilterQuery%>"
						class="<%="PREORDER".equals(typeFilter) ? "active" : ""%>"
						aria-current="<%="PREORDER".equals(typeFilter)%>">프리오더</a>
				</nav>
			</div>

			<form id="sortForm" action="Main.wa" method="get">
				<input type="hidden" name="category" value="<%=category%>">
				<input type="hidden" name="type" value="<%=typeFilter%>">
				<input type="hidden" name="keyword" value="<%=escapedKeyword%>">
				<select name="sort" class="sort-select" aria-label="프로젝트 정렬">
					<option value="amount" <%="amount".equals(sort) ? "selected" : ""%>>추천순 / 펀딩액순</option>
					<option value="rate" <%="rate".equals(sort) ? "selected" : ""%>>달성률 높은순</option>
					<option value="closing" <%="closing".equals(sort) ? "selected" : ""%>>마감 임박순</option>
					<option value="supporters" <%="supporters".equals(sort) ? "selected" : ""%>>서포터 많은순</option>
				</select>
				<noscript><button type="submit">정렬 적용</button></noscript>
			</form>
		</div>

		<p id="projectListError" role="status" hidden>프로젝트 목록을 불러오지 못했습니다. 다시 시도해 주세요.</p>
		<jsp:include page="/wadiz_project_grid.jsp" />

		<div class="bottom-banner-wrap">
			<div class="bottom-banner-inner">
				<div class="banner-text-group">
					<h3>지금 바로 SML에서 도전해 보세요!</h3>
					<p>프로젝트를 시작하고 메이커가 되어 보세요!</p>
				</div>
				<a href="Maker.wa" class="btn-maker-cta">
					프로젝트 만들기 <i class="fa-solid fa-chevron-right"></i>
				</a>
			</div>
			<img src="https://images.unsplash.com/photo-1517245386807-bb43f82c33c4?auto=format&fit=crop&w=800&q=80"
				class="banner-bg-img" alt="메이커 작업 배경">
		</div>
	</div>

	<!-- 윙 배너 (좌우측) -->
	<aside class="wing-left-banner">
		<a href="Support.wa?tab=faq" class="wing-safe-card">
			<span class="wing-safe-badge">SAFE FUNDING</span>
			<div class="wing-safe-icon">🛡️</div>
			<div class="wing-safe-title">S-M-L 100%<br>안심 펀딩 보증</div>
			<div class="wing-safe-sub">미달성·지연 시<br>전액 환불 안내 →</div>
		</a>
		<a href="Maker.wa" class="wing-promo-card">
			<div class="wing-promo-icon">🛠️</div>
			<div class="wing-promo-title">나만의 아이디어<br>펀딩 오픈하기</div>
			<div class="wing-promo-sub">메이커 스튜디오 →</div>
		</a>
	</aside>

	<aside class="wing-right-dock">
		<div class="wing-dock-title">
			👀 최근 본 프로젝트 <span id="wingRecentCount" class="wing-recent-count">0</span>
		</div>
		<div id="wingRecentList" class="wing-recent-thumbs"></div>
		<div class="wing-quick-links">
			<a href="Wish.wa" class="wing-quick-btn">💖 찜한 목록</a>
			<a href="Cart.wa" class="wing-quick-btn">🛒 장바구니</a>
			<a href="Support.wa" class="wing-quick-btn">🎧 고객센터</a>
			<a href="MyPage.wa" class="wing-quick-btn">👤 마이페이지</a>
			<button type="button" class="wing-quick-btn wing-quick-btn--top"
				onclick="window.scrollTo({top:0, behavior:'smooth'})">▲ 맨 위로</button>
		</div>
	</aside>

	<div id="comingSoonToast" class="coming-toast-popup"></div>

	<%@ include file="wadiz_footer.jsp"%>

	<script src="<%= request.getContextPath() %>/js/wadiz_main.js?v=1" defer></script>
	<script src="<%= request.getContextPath() %>/js/wadiz_ranking.js?v=4" defer></script>
	<script src="<%= request.getContextPath() %>/js/wadiz_popular_keywords.js?v=3" defer></script></body>
</html>