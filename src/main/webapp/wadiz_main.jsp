<%@ page language="java" contentType="text/html; charset=UTF-8"
	pageEncoding="UTF-8"%>
<%@ page
	import="java.util.*, wadiz.product.dto.ProductDTO"%>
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
List<String> categoryList = (List<String>) request.getAttribute("categoryList");
String rankingTime = (String) request.getAttribute("rankingTime");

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
<link rel="stylesheet" href="<%= request.getContextPath() %>/css/main_detail.css?v=40">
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

				<div class="user-account-group">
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
		</div>
	</header>

	<!-- 2. 상단 히어로 슬라이더 배너 & 실시간 랭킹 -->
	<div class="hero-section">
		<jsp:include page="/wadiz_hero_slider.jsp" />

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
			<a href="Main.wa?category=ALL&amp;sort=<%=sort%>"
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
			<a href="Main.wa?category=<%=c%>&amp;sort=<%=sort%>"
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
			</div>

			<form id="sortForm" action="Main.wa" method="get">
				<input type="hidden" name="category" value="<%=category%>">
				<input type="hidden" name="keyword" value="<%=escapedKeyword%>">
				<select name="sort" class="sort-select" aria-label="프로젝트 정렬">
					<option value="amount" <%="amount".equals(sort) ? "selected" : ""%>>추천순</option>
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
		<button type="button" class="wing-xmas-card" onclick="openXmasModal()">
			<span class="wing-xmas-badge">2026 WINTER</span>
			<div class="wing-xmas-icon">🎄</div>
			<div class="wing-xmas-title">MERRY<br>CHRISTMAS</div>
			<div class="wing-xmas-sub">S-M-L 연말 인사 →</div>
		</button>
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

	<%@ include file="wadiz_footer.jsp"%>

	<script src="<%= request.getContextPath() %>/js/wadiz_main.js?v=5" defer></script>
	<script src="<%= request.getContextPath() %>/js/wadiz_ranking.js?v=4" defer></script>
	<script src="<%= request.getContextPath() %>/js/wadiz_popular_keywords.js?v=3" defer></script>
	
<!-- 🎄 크리스마스 트리 GIF 모달 -->
<div id="xmasModal" class="xmas-modal-backdrop" onclick="if(event.target === this) closeXmasModal();" aria-hidden="true">
	<div class="xmas-modal-box" role="dialog" aria-modal="true" aria-labelledby="xmasModalTitle">
		<button type="button" class="xmas-modal-close" onclick="closeXmasModal()" aria-label="닫기">&times;</button>
		<div class="xmas-modal-head">
			<span class="xmas-modal-pill">🎄 S-M-L 2026 HOLIDAY</span>
			<h3 id="xmasModalTitle">따뜻한 연말 보내세요!</h3>
		</div>
		<div class="xmas-gif-wrap">
			<img id="xmasGifImg"
			     data-src="<%= request.getContextPath() %>/images/christmas-tree.gif"
			     alt="Merry Christmas ASCII Tree">
		</div>
		<p class="xmas-modal-desc">올 한 해도 S-M-L과 함께해 주셔서 감사합니다.</p>
		<button type="button" class="xmas-modal-btn" onclick="closeXmasModal()">닫기</button>
	</div>
</div>
</body>
</html>
