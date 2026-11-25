<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.text.NumberFormat, java.time.LocalDate, wadiz.product.dto.ProductDTO" %>
<%
    request.setCharacterEncoding("UTF-8");

    ProductDTO p = (ProductDTO) request.getAttribute("product");
    if (p == null) {
        String idParam = request.getParameter("id");
        response.sendRedirect("Detail.wa" + (idParam != null ? "?id=" + idParam : ""));
        return;
    }

    List<String[]> comments = (List<String[]>) request.getAttribute("comments");
    if (comments == null) comments = new ArrayList<String[]>();

    List<ProductDTO> relatedList = (List<ProductDTO>) request.getAttribute("relatedList");
    if (relatedList == null) relatedList = new ArrayList<ProductDTO>();

    NumberFormat nf = NumberFormat.getInstance();
    int barWidth = (int) Math.min(p.getAchievementRate(), 100);

    int unitPrice = p.getPrice() > 0 ? p.getPrice() : 25000;
    int price2 = Math.max(0, (unitPrice * 2) - 1000);
    int price3 = Math.max(0, (unitPrice * 3) - 2000);

    Map<String, String> loginUser = (Map<String, String>) session.getAttribute("loginUser");
    String sessionUserId = (String) session.getAttribute("user_id");
    String sessionUserName = (String) session.getAttribute("user_name");
    String sessionUserRole = (String) session.getAttribute("role");

    if (loginUser != null) {
        if (sessionUserId == null) sessionUserId = loginUser.get("userId") != null ? loginUser.get("userId") : loginUser.get("id");
        if (sessionUserName == null) sessionUserName = loginUser.get("name");
        if (sessionUserRole == null) sessionUserRole = loginUser.get("role");
    }

    boolean isAdmin = "admin".equalsIgnoreCase(sessionUserId)
                   || "ADMIN".equalsIgnoreCase(sessionUserRole)
                   || "관리자".equals(sessionUserName);

    double avgRating = 5.0;
    int reviewOnlyCount = 0;
    int ratingSum = 0;
    for (String[] c : comments) {
        if (c[2] != null && !c[2].startsWith("[문의") && !c[2].startsWith("[메이커 답변]")) {
            reviewOnlyCount++;
            try { ratingSum += Integer.parseInt(c[4]); } catch (Exception e) { ratingSum += 5; }
        }
    }
    if (reviewOnlyCount > 0) {
        avgRating = Math.round((ratingSum * 10.0) / reviewOnlyCount) / 10.0;
    }

    LocalDate today = LocalDate.now();
    LocalDate endDate = p.getFundingEndDate() != null ? p.getFundingEndDate() : today.plusDays(Math.max(1, p.getRemainingDay()));
    boolean fundingOpen = p.isFundingOpen();
    LocalDate shipDate = endDate.plusDays(7);

    wadiz.maker.dao.MakerManageDAO mmDao = new wadiz.maker.dao.MakerManageDAO();
    String customStory = mmDao.getCustomStory(p.getId());
    List<String[]> customNewsList = mmDao.getProjectNews(p.getId());
    int totalNewsCount = 3 + customNewsList.size();

    String wishUserId = sessionUserId != null ? sessionUserId : "user1";
    boolean isWished = false;
    try {
        wadiz.cart.dao.WishDAO wishDao = new wadiz.cart.dao.WishDAO();
        List<ProductDTO> myWishes = wishDao.getWishList(wishUserId);
        if (myWishes != null) {
            for (ProductDTO wp : myWishes) {
                if (wp.getId() == p.getId()) {
                    isWished = true;
                    break;
                }
            }
        }
    } catch (Exception ignored) {}

    String safeTitleAttr = p.getTitle() != null ? p.getTitle().replace("\"", "&quot;").replace("\n", " ") : "";
    String safeThumbAttr = p.getThumbnailUrl() != null ? p.getThumbnailUrl().replace("\"", "&quot;") : "";
%>
<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><%= p.getTitle() %> - S-M-L</title>
    <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css" />
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/wadiz_style.css?v=18">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/detail.css?v=1">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/notify.css?v=1">
</head>
<body>

<header>
    <div class="gnb-top">
        <div class="gnb-left">
            <a href="Main.wa" class="logo">S-M-L</a>
        </div>

        <div class="user-menu">
            <a href="Maker.wa" class="btn-maker">+ 프로젝트 만들기</a>
            <a href="Support.wa" class="btn-header">고객센터 🎧</a>
            <a href="Wish.wa" class="btn-wishlist">찜 목록 💖</a>
            <a href="Cart.wa" class="btn-wishlist">장바구니 🛒</a>
            <%@ include file="wadiz_notify.jsp" %>
            <a href="Main.wa" class="btn-admin">← 메인 스토어로</a>
        </div>
    </div>
</header>

<div id="detailPage" class="container detail-container"
     data-product-id="<%= p.getId() %>"
     data-unit-price="<%= unitPrice %>"
     data-product-title="<%= safeTitleAttr %>"
     data-product-thumb="<%= safeThumbAttr %>">

    <div class="detail-header-wrap">
        <div class="detail-meta-row">
            <span class="detail-cat-pill"><%= p.getCategory() %></span>
            <span class="detail-project-no">프로젝트 번호 #<%= p.getId() %></span>
            <span class="detail-rating-summary">★ <%= avgRating %> (<%= comments.size() %>건의 참여 의견)</span>
        </div>
        <h1 class="detail-page-title"><%= p.getTitle() %></h1>
    </div>

    <div class="detail-main-grid">

        <!-- 좌측 컬럼: 5대 시그니처 탭 -->
        <div>
            <div class="detail-thumb-wrap">
                <img src="<%= p.getThumbnailUrl() %>" alt="<%= p.getTitle() %>" class="detail-thumb-img"
                     onerror="this.src='https://placehold.co/800x500/f1f3f5/adb5bd?text=S-M-L+Project';">
                <button type="button"
                        class="btn-wish detail-wish-btn <%= isWished ? "active" : "" %>"
                        onclick="toggleDetailWish(event, this, <%= p.getId() %>)"
                        title="찜하기">
                    <i class="<%= isWished ? "fa-solid" : "fa-regular" %> fa-heart"></i>
                </button>
            </div>

            <div class="detail-core-box">
                <div class="detail-core-label">💡 프로젝트 핵심 포인트</div>
                <div class="detail-core-text">
                    <%= (p.getCoreMessage() != null && !p.getCoreMessage().isEmpty())
                        ? p.getCoreMessage()
                        : "오직 S-M-L 서포터님들을 위해 준비한 특별 얼리버드 혜택과 검증된 품질의 리워드를 지금 만나보세요." %>
                </div>
            </div>

            <!-- 5대 탭 네비게이션 -->
            <div class="detail-tab-nav">
                <button type="button" class="detail-tab-btn active" id="dtab-btn-story" onclick="switchDetailTab('story')">
                    📖 스토리
                </button>
                <button type="button" class="detail-tab-btn" id="dtab-btn-news" onclick="switchDetailTab('news')">
                    📣 새소식 <span class="detail-tab-badge"><%= totalNewsCount %></span>
                </button>
                <button type="button" class="detail-tab-btn" id="dtab-btn-community" onclick="switchDetailTab('community')">
                    💬 서포터 리뷰 · 문의 <span class="detail-tab-badge"><%= comments.size() %></span>
                </button>
                <button type="button" class="detail-tab-btn" id="dtab-btn-policy" onclick="switchDetailTab('policy')">
                    🛡️ 반환 · 정책
                </button>
                <button type="button" class="detail-tab-btn detail-tab-btn--report" id="dtab-btn-report" onclick="switchDetailTab('report')">
                    🚨 신고
                </button>
            </div>

            <!-- [탭 1] 스토리 -->
            <div class="detail-tab-pane active" id="dtab-pane-story">
                <div class="panel">
                    <h3>✨ 왜 이 프로젝트를 후원해야 할까요?</h3>
                    <p class="detail-story-text">
                        <% if (customStory != null && !customStory.trim().isEmpty()) { %>
                            <%= customStory %>
                        <% } else { %>
                            안녕하세요, 서포터 여러분! <strong><%= p.getMaker() %></strong>입니다.<br>
                            저희는 기존 시장의 유통 마진과 불필요한 거품을 걷어내고, 오직 제품의 본질과 성능에만 집중하여 이번 <strong>[<%= p.getTitle() %>]</strong> 프로젝트를 기획했습니다. 수개월간의 샘플 테스트와 서포터 사전 피드백을 거쳐 완성된 리워드를 S-M-L 단독 혜택가로 가장 먼저 경험해 보세요!
                        <% } %>
                    </p>

                    <div class="detail-feature-grid">
                        <div class="detail-feature-card">
                            <div class="detail-feature-icon">🔬</div>
                            <div class="detail-feature-title">엄격한 품질 검수</div>
                            <div class="detail-feature-desc">출고 전 전수 검수 진행</div>
                        </div>
                        <div class="detail-feature-card">
                            <div class="detail-feature-icon">🎁</div>
                            <div class="detail-feature-title">단독 얼리버드 혜택</div>
                            <div class="detail-feature-desc">다구매 시 추가 할인 적용</div>
                        </div>
                        <div class="detail-feature-card">
                            <div class="detail-feature-icon">🛡️</div>
                            <div class="detail-feature-title">100% 안심 보증</div>
                            <div class="detail-feature-desc">하자/지연 시 전액 환불</div>
                        </div>
                    </div>

                    <h3 class="detail-spec-heading">📋 전자상거래 상품정보 제공고시</h3>
                    <table class="spec-info-table">
                        <tr>
                            <th>품명 및 모델명</th>
                            <td><%= p.getTitle() %> (SML-<%= p.getId() %>)</td>
                        </tr>
                        <tr>
                            <th>카테고리</th>
                            <td><%= p.getCategory() %></td>
                        </tr>
                        <tr>
                            <th>제조자(메이커) 및 원산지</th>
                            <td><%= p.getMaker() %> / 대한민국 (공식 정품 파트너)</td>
                        </tr>
                        <tr>
                            <th>KC 인증 및 품질보증기준</th>
                            <td>국가통합인증(KC) 기준 준수 · 관련 법 및 소비자분쟁해결기준에 따름 (무상 A/S 1년)</td>
                        </tr>
                        <tr>
                            <th>예상 발송 시작일 / 택배사</th>
                            <td><%= shipDate %>부터 CJ대한통운 순차 발송 (전 옵션 무료배송)</td>
                        </tr>
                        <tr>
                            <th>A/S 책임자와 전화번호</th>
                            <td><%= p.getMaker() %> 고객지원팀 &amp; S-M-L 안심케어 센터 (1661-9056)</td>
                        </tr>
                    </table>
                </div>
            </div>

            <!-- [탭 2] 메이커 새소식 -->
            <div class="detail-tab-pane" id="dtab-pane-news">
                <div class="panel">
                    <div class="detail-news-top">
                        <h3>📣 메이커 새소식 (총 <%= totalNewsCount %>건)</h3>
                        <span class="detail-news-sub">리워드 생산 현황 및 이벤트 공지</span>
                    </div>

                    <% for (String[] cn : customNewsList) { %>
                        <div class="news-item-card open">
                            <div class="news-item-header" onclick="this.parentElement.classList.toggle('open')">
                                <div>
                                    <span class="news-cat-tag"><%= cn[1] %></span>
                                    <strong class="news-title-text"><%= cn[2] %></strong>
                                </div>
                                <span class="news-date-text"><%= cn[4] %> <i class="fa-solid fa-chevron-down"></i></span>
                            </div>
                            <div class="news-item-body news-item-body--pre"><%= cn[3] %></div>
                        </div>
                    <% } %>

                    <div class="news-item-card <%= customNewsList.isEmpty() ? "open" : "" %>">
                        <div class="news-item-header" onclick="this.parentElement.classList.toggle('open')">
                            <div>
                                <span class="news-cat-tag">🎁 이벤트</span>
                                <strong class="news-title-text">[100% 당첨] 72시간 내 펀딩 참여 + 응원 리뷰 작성 시 전용 사은품 증정!</strong>
                            </div>
                            <span class="news-date-text">2026-11-14 <i class="fa-solid fa-chevron-down"></i></span>
                        </div>
                        <div class="news-item-body">
                            안녕하세요 서포터님! <strong><%= p.getMaker() %></strong>입니다. 🎉<br>
                            오픈 직후 보내주신 뜨거운 성원에 보답하고자 <strong>72시간 한정 스페셜 기프트 이벤트</strong>를 준비했습니다!<br><br>
                            • <strong>참여 대상:</strong> 본 프로젝트 리워드 펀딩에 참여하시고 [서포터 리뷰·문의] 탭에 응원 한마디를 남겨주신 모든 서포터님<br>
                            • <strong>증정 혜택:</strong> 본품 발송 시 스페셜 기프트 패키지 100% 동봉 발송 (별도 신청 불필요)
                        </div>
                    </div>

                    <div class="news-item-card">
                        <div class="news-item-header" onclick="this.parentElement.classList.toggle('open')">
                            <div>
                                <span class="news-cat-tag news-cat-tag--prod">🏭 생산공지</span>
                                <strong class="news-title-text">[1차 검수 완료] 원자재 입고 및 본품 양산 라인 가동 현장을 공개합니다</strong>
                            </div>
                            <span class="news-date-text">2026-11-11 <i class="fa-solid fa-chevron-down"></i></span>
                        </div>
                        <div class="news-item-body">
                            서포터님들께 약속드린 발송 일정(<strong><%= shipDate %></strong>)을 정확히 지키기 위해 현재 1차 원자재 검수 및 본품 생산 라인 가동을 완료했습니다. 불량률 0%를 목표로 전 직원이 꼼꼼하게 검수하여 안전하게 배송해 드리겠습니다!
                        </div>
                    </div>

                    <div class="news-item-card">
                        <div class="news-item-header" onclick="this.parentElement.classList.toggle('open')">
                            <div>
                                <span class="news-cat-tag news-cat-tag--notice">📢 안내사항</span>
                                <strong class="news-title-text">자주 묻는 리워드 수량 할인 및 배송지 변경 방법 안내</strong>
                            </div>
                            <span class="news-date-text">2026-11-08 <i class="fa-solid fa-chevron-down"></i></span>
                        </div>
                        <div class="news-item-body">
                            우측 수량 선택창에서 원하시는 수량을 선택하시면 다구매 할인이 자동 적용됩니다. 결제 후 배송지 변경이나 영수증 출력은 언제든 <strong>[마이페이지 &gt; 주문 상세]</strong>에서 가능합니다.
                        </div>
                    </div>
                </div>
            </div>

            <!-- [탭 3] 서포터 리뷰 · 문의 -->
            <div class="detail-tab-pane" id="dtab-pane-community">
                <div class="panel">
                    <h3>💬 서포터 응원 리뷰 · 메이커 문의 (<%= comments.size() %>건)</h3>

                    <form action="CommentAdd.wa" method="post" class="detail-comment-form">
                        <input type="hidden" name="id" value="<%= p.getId() %>">
                        <input type="hidden" name="product_id" value="<%= p.getId() %>">
                        <input type="hidden" name="productId" value="<%= p.getId() %>">
                        <div class="detail-comment-row">
                            <select name="rating">
                                <option value="5">★★★★★ (5점 최고예요)</option>
                                <option value="4">★★★★☆ (4점 만족해요)</option>
                                <option value="3">★★★☆☆ (3점 보통이에요)</option>
                                <option value="2">★★☆☆☆ (2점 아쉬워요)</option>
                                <option value="1">★☆☆☆☆ (1점 별로예요)</option>
                            </select>
                            <input type="text" name="content" placeholder="메이커를 향한 응원 한마디나 리워드 후기를 남겨주세요!" required>
                            <button type="submit" class="detail-comment-submit">등록하기</button>
                        </div>
                    </form>

                    <% if (comments.isEmpty()) { %>
                        <div class="detail-comment-empty">
                            아직 작성된 응원 리뷰가 없습니다. 첫 번째 응원 주인공이 되어보세요!
                        </div>
                    <% } else {
                        List<String[]> parentList = new ArrayList<String[]>();
                        List<String[]> replyList = new ArrayList<String[]>();
                        for (String[] c : comments) {
                            if (c[2] != null && c[2].startsWith("[메이커 답변")) {
                                replyList.add(c);
                            } else {
                                parentList.add(c);
                            }
                        }

                        Map<String, List<String[]>> replyMap = new HashMap<String, List<String[]>>();
                        Collections.reverse(replyList);
                        for (String[] r : replyList) {
                            String rc = r[2];
                            String targetParentId = null;

                            if (rc.startsWith("[메이커 답변#")) {
                                int closeIdx = rc.indexOf("]");
                                if (closeIdx > 8) targetParentId = rc.substring(8, closeIdx).trim();
                            }
                            if (targetParentId == null) {
                                for (String[] par : parentList) {
                                    if (rc.contains("@" + par[0])) {
                                        targetParentId = par.length > 5 ? par[5] : "0";
                                        break;
                                    }
                                }
                            }
                            if (targetParentId == null && !parentList.isEmpty()) {
                                targetParentId = parentList.get(0).length > 5 ? parentList.get(0)[5] : "0";
                            }
                            if (targetParentId != null) {
                                replyMap.computeIfAbsent(targetParentId, k -> new ArrayList<String[]>()).add(r);
                            }
                        }

                        for (String[] c : parentList) {
                            String cWriterName = c[0];
                            String cWriterId = c[1];
                            String cContent = c[2];
                            String cDate = c[3];
                            int cRating = 5;
                            try { cRating = Integer.parseInt(c[4]); } catch (Exception ignored) {}
                            String cId = c.length > 5 ? c[5] : "0";
                            boolean isInq = cContent != null && cContent.startsWith("[문의");
                            boolean canDel = isAdmin || (sessionUserId != null && sessionUserId.equals(cWriterId));
                            List<String[]> childReplies = replyMap.get(cId);
                    %>
                        <div class="detail-comment-item <%= (childReplies != null && !childReplies.isEmpty()) ? "has-replies" : "" %>">
                            <div>
                                <div class="detail-comment-meta">
                                    <% if (isInq) { %>
                                        <span class="badge-qna">질문</span>
                                    <% } else { %>
                                        <span class="badge-review">리뷰</span>
                                    <% } %>
                                    <strong class="comment-writer"><%= cWriterName %></strong>
                                    <% if (!isInq) { %>
                                        <span class="comment-stars">
                                            <% for (int s = 0; s < cRating; s++) { %>★<% } %><% for (int s = cRating; s < 5; s++) { %>☆<% } %>
                                        </span>
                                    <% } %>
                                    <span class="comment-date"><%= cDate %></span>
                                </div>
                                <div class="comment-body"><%= cContent %></div>
                            </div>
                            <% if (canDel && !"0".equals(cId)) { %>
                                <form action="CommentAdd.wa" method="post" onsubmit="return confirm('이 글을 삭제하시겠습니까?');">
                                    <input type="hidden" name="mode" value="delete">
                                    <input type="hidden" name="comment_id" value="<%= cId %>">
                                    <input type="hidden" name="id" value="<%= p.getId() %>">
                                    <input type="hidden" name="product_id" value="<%= p.getId() %>">
                                    <button type="submit" class="btn-review-del">삭제</button>
                                </form>
                            <% } %>
                        </div>

                        <% if (childReplies != null && !childReplies.isEmpty()) {
                            for (String[] r : childReplies) {
                                String rWriterName = r[0];
                                String rWriterId = r[1];
                                String rContent = r[2].replaceFirst("^\\[메이커 답변(?:#\\d+)?\\]\\s*", "");
                                String rDate = r[3];
                                String rId = r.length > 5 ? r[5] : "0";
                                boolean canDelReply = isAdmin || (sessionUserId != null && sessionUserId.equals(rWriterId));
                        %>
                            <div class="detail-reply-item">
                                <div class="detail-reply-inner">
                                    <span class="detail-reply-arrow">↳</span>
                                    <div>
                                        <div class="detail-reply-meta">
                                            <span class="badge-reply">답변</span>
                                            <strong class="comment-writer"><%= rWriterName %></strong>
                                            <span class="reply-date"><%= rDate %></span>
                                        </div>
                                        <div class="reply-body"><%= rContent %></div>
                                    </div>
                                </div>
                                <% if (canDelReply && !"0".equals(rId)) { %>
                                    <form action="CommentAdd.wa" method="post" onsubmit="return confirm('이 답변을 삭제하시겠습니까?');">
                                        <input type="hidden" name="mode" value="delete">
                                        <input type="hidden" name="comment_id" value="<%= rId %>">
                                        <input type="hidden" name="id" value="<%= p.getId() %>">
                                        <input type="hidden" name="product_id" value="<%= p.getId() %>">
                                        <button type="submit" class="btn-review-del">삭제</button>
                                    </form>
                                <% } %>
                            </div>
                        <%  }
                           } %>
                    <%  }
                       } %>
                </div>
            </div>

            <!-- [탭 4] 반환 · 정책 -->
            <div class="detail-tab-pane" id="dtab-pane-policy">
                <div class="panel">
                    <h3>🛡️ S-M-L 100% 안심 펀딩금 반환 정책</h3>
                    <div class="detail-policy-banner">
                        <strong>✔ 프로젝트 종료 전 언제든 100% 즉시 결제 취소 가능!</strong><br>
                        펀딩 진행 기간 중에는 <strong>[마이페이지 &gt; 주문·펀딩 참여 내역]</strong>에서 위약금이나 수수료 없이 클릭 한 번으로 즉시 전액 환불(결제 취소)을 받으실 수 있습니다.
                    </div>

                    <table class="spec-info-table">
                        <tr>
                            <th>리워드 발송 지연 시</th>
                            <td>약속된 예상 발송 시작일(<strong><%= shipDate %></strong>)로부터 7일 이상 발송이 지연될 경우, 서포터 신청 시 100% 전액 펀딩금을 반환해 드립니다.</td>
                        </tr>
                        <tr>
                            <th>리워드 초기 불량 및 하자</th>
                            <td>리워드 수령 후 14일 이내 발생한 초기 불량 및 파손의 경우 무상 새 제품 교환 또는 100% 전액 환불이 보장됩니다. (왕복 배송비 메이커 전액 부담)</td>
                        </tr>
                        <tr>
                            <th>A/S 보증 기간 및 접수처</th>
                            <td>리워드 수령일로부터 1년간 무상 A/S 보증 (우측 상단 <strong>[💬 1:1 문의]</strong> 또는 S-M-L 고객센터 1661-9056)</td>
                        </tr>
                    </table>
                </div>
            </div>

            <!-- [탭 5] 프로젝트 신고 -->
            <div class="detail-tab-pane" id="dtab-pane-report">
                <div class="panel">
                    <h3 class="detail-report-heading">🚨 프로젝트 신고하기</h3>
                    <div class="detail-report-notice">
                        허위·과장 광고, 타인 지식재산권 침해, 시중 유통 제품 재판매 등 운영 정책에 위반되는 프로젝트라면 아래 양식으로 신고해 주세요. 접수된 신고는 관리자가 확인 후 조치합니다.
                    </div>

                    <form action="Support.wa" method="post" onsubmit="return prepareReportSubmit()">
                        <input type="hidden" name="mode" value="write">
                        <input type="hidden" name="category" value="메이커/입점">
                        <input type="hidden" name="writer_name" value="<%= (sessionUserName != null && !sessionUserName.isEmpty()) ? sessionUserName : "익명서포터" %>">
                        <input type="hidden" name="is_secret" value="1">
                        <input type="hidden" name="title" id="reportFinalTitle" value="">

                        <label class="input-label">신고 사유 선택 *</label>
                        <select id="reportReasonSelect" class="input-field detail-report-select">
                            <option value="허위·과장 광고 의심">허위·과장 광고 의심</option>
                            <option value="타사 제품 도용 / 지식재산권 침해">타사 제품 도용 / 지식재산권 침해</option>
                            <option value="시중 기존 유통 제품 재판매">시중 기존 유통 제품 재판매</option>
                            <option value="부적절한 콘텐츠 / 법령 위반">부적절한 콘텐츠 / 법령 위반</option>
                            <option value="기타 운영 정책 위반">기타 운영 정책 위반</option>
                        </select>

                        <label class="input-label">상세 신고 내용 *</label>
                        <textarea name="content" id="reportDetailText" class="input-field detail-report-textarea" rows="4"
                                  placeholder="신고 사유와 근거(링크, 상세 설명 등)를 구체적으로 작성해 주세요." required></textarea>

                        <button type="submit" class="btn-report-submit">🚨 관리자 센터로 신고 접수하기</button>
                    </form>
                </div>
            </div>
        </div>

        <!-- 우측 컬럼: 펀딩 현황 + 메이커 신뢰도 + 수량 선택 -->
        <aside class="detail-sidebar">

            <div class="panel detail-status-panel">
                <div class="detail-status-top">
                    <span class="detail-dday"><%= fundingOpen ? p.getRemainingDay() + "일 남음" : ("SUCCESS".equals(p.getFundingState()) ? "펀딩 성공" : "펀딩 종료") %></span>
                    <span class="detail-target">목표금액 <%= nf.format(p.getTargetAmount()) %>원</span>
                </div>

                <div class="detail-amount-row">
                    <%= nf.format(p.getTotalAmount()) %><span class="detail-amount-unit">원 달성</span>
                    <span class="detail-rate-num"><%= nf.format(p.getAchievementRate()) %>%</span>
                </div>

                <div class="progress-bar detail-progress-bar">
                    <div class="progress-fill" style="width:<%= barWidth %>%;"></div>
                </div>

                <div class="detail-supporters">
                    현재 <strong><%= nf.format(p.getSupporters()) %>명</strong>의 서포터가 함께하고 있습니다.
                </div>

                <div class="detail-schedule-box">
                    <div class="detail-schedule-row"><span>📅 펀딩 마감일</span><strong><%= endDate %></strong></div>
                    <div class="detail-schedule-row"><span>🚚 리워드 예상 발송일</span><strong class="detail-ship-date"><%= shipDate %> 순차 발송</strong></div>
                    <div class="detail-schedule-row"><span>📦 배송비</span><strong>전 옵션 무료배송</strong></div>
                </div>
            </div>

            <div class="maker-trust-card">
                <div class="maker-trust-head">
                    <div class="maker-trust-profile">
                        <div class="maker-trust-avatar">
                            <%= p.getMaker() != null && !p.getMaker().isEmpty() ? p.getMaker().substring(0, 1) : "M" %>
                        </div>
                        <div>
                            <div class="maker-verified-label">VERIFIED MAKER</div>
                            <div class="maker-trust-name"><%= p.getMaker() %></div>
                        </div>
                    </div>
                    <button type="button" class="btn-maker-inquiry" onclick="openMakerInquiryModal()">
                        💬 1:1 문의
                    </button>
                </div>

                <div class="maker-trust-metrics">
                    <div>
                        <div class="maker-metric-label">메이커 평점</div>
                        <div class="maker-metric-val">⭐ <%= avgRating %></div>
                    </div>
                    <div class="maker-metric-mid">
                        <div class="maker-metric-label">문의 응답률</div>
                        <div class="maker-metric-val maker-metric-val--green">99.2%</div>
                    </div>
                    <div>
                        <div class="maker-metric-label">안심보증</div>
                        <div class="maker-metric-val maker-metric-val--blue">인증완료</div>
                    </div>
                </div>
            </div>

            <% if (!fundingOpen) { %>
            <div class="panel detail-qty-panel">
                <h3>펀딩이 종료되었습니다.</h3>
                <p>종료된 프로젝트에는 펀딩에 참여할 수 없습니다.</p>
            </div>
            <% } else { %>
            <div class="panel detail-qty-panel">
                <h3>📦 수량 선택 (다구매 자동 할인)</h3>

                <div class="reward-option-card selected" id="qty-card-1" onclick="setDetailQty(1)">
                    <div class="reward-opt-top">
                        <span class="reward-opt-price reward-opt-price--primary"><%= nf.format(unitPrice) %>원</span>
                        <span class="reward-opt-badge reward-opt-badge--base">기본가</span>
                    </div>
                    <div class="reward-opt-title">1개 구매</div>
                    <div class="reward-opt-desc">본품 1개 + 무료배송</div>
                </div>

                <div class="reward-option-card" id="qty-card-2" onclick="setDetailQty(2)">
                    <div class="reward-opt-top">
                        <div>
                            <span class="reward-opt-price"><%= nf.format(price2) %>원</span>
                            <span class="reward-opt-orig"><%= nf.format(unitPrice * 2) %>원</span>
                        </div>
                        <span class="reward-opt-badge reward-opt-badge--mint">1,000원 할인</span>
                    </div>
                    <div class="reward-opt-title">2개 구매</div>
                    <div class="reward-opt-desc">본품 2개 + 1,000원 즉시 할인 + 무료배송</div>
                </div>

                <div class="reward-option-card" id="qty-card-3" onclick="setDetailQty(3)">
                    <div class="reward-opt-top">
                        <div>
                            <span class="reward-opt-price"><%= nf.format(price3) %>원</span>
                            <span class="reward-opt-orig"><%= nf.format(unitPrice * 3) %>원</span>
                        </div>
                        <span class="reward-opt-badge reward-opt-badge--gold">2,000원 할인</span>
                    </div>
                    <div class="reward-opt-title">3개 구매</div>
                    <div class="reward-opt-desc">본품 3개 + 2,000원 즉시 할인 + 무료배송</div>
                </div>

                <div class="detail-qty-stepper">
                    <span class="detail-qty-label">직접 수량 조절</span>
                    <div class="detail-qty-btns">
                        <button type="button" class="detail-qty-btn" onclick="changeDetailQty(-1)">-</button>
                        <strong id="detailQtyText" class="detail-qty-num">1</strong>
                        <button type="button" class="detail-qty-btn" onclick="changeDetailQty(1)">+</button>
                    </div>
                </div>

                <div class="detail-total-row">
                    <span class="detail-total-label">총 펀딩 결제 예정 금액</span>
                    <strong id="detailTotalPriceText" class="detail-total-price"><%= nf.format(unitPrice) %>원</strong>
                </div>
                <div id="detailDiscountInfo" class="detail-discount-info"></div>

                <form id="directOrderForm" action="OrderForm.wa" method="post">
                    <input type="hidden" name="id" value="<%= p.getId() %>">
                    <input type="hidden" name="product_id" value="<%= p.getId() %>">
                    <input type="hidden" name="productId" value="<%= p.getId() %>">
                    <input type="hidden" name="reward_name" id="formRewardName" value="본품 1개 (기본가)">
                    <input type="hidden" name="rewardName" id="formRewardName2" value="본품 1개 (기본가)">
                    <input type="hidden" name="unit_price" id="formUnitPrice" value="<%= unitPrice %>">
                    <input type="hidden" name="price" id="formUnitPrice2" value="<%= unitPrice %>">
                    <input type="hidden" name="quantity" id="formQuantity" value="1">
                    <input type="hidden" name="amount" id="formTotalAmount" value="<%= unitPrice %>">
                    <input type="hidden" name="totalAmount" id="formTotalAmount2" value="<%= unitPrice %>">
                    <% if (Boolean.TRUE.equals(request.getAttribute("fundingOpen"))) { %>
                        <button type="submit" class="btn-pay btn-pay--detail">🚀 지금 펀딩 참여하기</button>
                    <% } %>
                </form>

                <form action="Cart.wa" method="post">
                    <input type="hidden" name="mode" value="add">
                    <input type="hidden" name="id" value="<%= p.getId() %>">
                    <input type="hidden" name="product_id" value="<%= p.getId() %>">
                    <input type="hidden" name="productId" value="<%= p.getId() %>">
                    <input type="hidden" name="reward_name" id="cartRewardName" value="본품 1개 (기본가)">
                    <input type="hidden" name="rewardName" id="cartRewardName2" value="본품 1개 (기본가)">
                    <input type="hidden" name="unit_price" id="cartUnitPrice" value="<%= unitPrice %>">
                    <input type="hidden" name="price" id="cartUnitPrice2" value="<%= unitPrice %>">
                    <input type="hidden" name="quantity" id="cartQuantity" value="1">
                    <% if (Boolean.TRUE.equals(request.getAttribute("fundingOpen"))) { %>
                        <button type="submit" class="btn-cart-add">🛒 장바구니 담기</button>
                    <% } %>
                </form>
            </div>

            <% } %>
        </aside>

    </div>

    <% if (!relatedList.isEmpty()) { %>
    <div class="detail-related-section">
        <h3 class="detail-related-heading">🔥 서포터님이 좋아할 만한 연관 프로젝트</h3>
        <div class="detail-related-grid">
            <% for (int i = 0; i < Math.min(4, relatedList.size()); i++) {
                ProductDTO rp = relatedList.get(i);
            %>
                <a href="Detail.wa?id=<%= rp.getId() %>" class="card detail-related-card">
                    <div class="thumb-box">
                        <img src="<%= rp.getThumbnailUrl() %>" onerror="this.src='https://placehold.co/400x300/f1f3f5/adb5bd?text=S-M-L';">
                    </div>
                    <div class="card-body">
                        <div class="maker-name"><%= rp.getMaker() %> · <%= rp.getCategory() %></div>
                        <div class="card-title"><%= rp.getTitle() %></div>
                        <div class="detail-related-stat">
                            <%= nf.format(rp.getAchievementRate()) %>% 달성 · <%= nf.format(rp.getTotalAmount()) %>원
                        </div>
                    </div>
                </a>
            <% } %>
        </div>
    </div>
    <% } %>

</div>

<!-- 메이커 1:1 문의 모달 -->
<div id="makerInquiryModal" class="modal-overlay">
    <div class="modal-box inquiry-modal-box">
        <button type="button" class="modal-close" onclick="closeMakerInquiryModal()">&times;</button>
        <h3 class="inquiry-modal-title">💬 메이커에게 1:1 문의하기</h3>
        <p class="inquiry-modal-desc">
            <strong><%= p.getMaker() %></strong> 메이커에게 리워드 구성이나 일정에 대해 궁금한 점을 남겨주세요.
        </p>
        <form action="CommentAdd.wa" method="post" onsubmit="prepareInquiryText()">
            <input type="hidden" name="id" value="<%= p.getId() %>">
            <input type="hidden" name="product_id" value="<%= p.getId() %>">
            <input type="hidden" name="productId" value="<%= p.getId() %>">
            <input type="hidden" name="rating" value="5">
            <input type="hidden" name="content" id="finalInquiryContent">

            <label class="input-label">문의 유형</label>
            <select id="inqTypeSelect" class="input-field inquiry-type-select">
                <option value="리워드/옵션">🎁 리워드 구성 및 옵션 문의</option>
                <option value="배송/일정">🚚 발송 일정 및 배송 문의</option>
                <option value="교환/AS">🛡️ 교환·펀딩금 반환·A/S 문의</option>
            </select>

            <label class="input-label">문의 내용 *</label>
            <textarea id="inqRawText" class="input-field" rows="4" placeholder="궁금하신 내용을 입력해 주세요." required></textarea>

            <button type="submit" class="btn-login inquiry-submit-btn">문의 등록하기</button>
        </form>
    </div>
</div>

<%@ include file="wadiz_footer.jsp" %>

<script src="<%= request.getContextPath() %>/js/wadiz_detail.js?v=1" defer></script>
</body>
</html>
