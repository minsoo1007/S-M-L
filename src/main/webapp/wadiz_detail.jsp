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
    LocalDate endDate = today.plusDays(Math.max(1, p.getRemainingDay()));
    LocalDate shipDate = endDate.plusDays(7);

    wadiz.maker.dao.MakerManageDAO mmDao = new wadiz.maker.dao.MakerManageDAO();
    String customStory = mmDao.getCustomStory(p.getId());
    List<String[]> customNewsList = mmDao.getProjectNews(p.getId());
    int totalNewsCount = 3 + customNewsList.size();
    
 // 현재 사용자의 찜 여부 확인 (WadizWishAction과 동일한 기준)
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
%>
<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><%= p.getTitle() %> - S-M-L</title>
    <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css" />
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <link rel="stylesheet" href="wadiz_style.css?v=18">
</head>
<body>

<header>
    <div class="gnb-top">
        <div class="gnb-left">
            <a href="Main.wa" class="logo">S-M-L</a>
            <nav class="gnb-nav">
                <a href="Main.wa?type=REWARD" class="<%= !"PREORDER".equals(p.getProductType()) ? "active" : "" %>">펀딩+</a>
                <a href="Main.wa?type=PREORDER" class="<%= "PREORDER".equals(p.getProductType()) ? "active" : "" %>">프리오더</a>
            </nav>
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

<div class="container" style="max-width:1200px; margin-top:28px;">

    <div style="margin-bottom:22px;">
        <div style="display:flex; align-items:center; gap:8px; margin-bottom:8px; flex-wrap:wrap;">
            <span style="background:#e6fcf5; color:#0ca678; font-size:12px; font-weight:800; padding:4px 10px; border-radius:20px;">
                <%= "PREORDER".equals(p.getProductType()) ? "프리오더" : "펀딩+" %> · <%= p.getCategory() %>
            </span>
            <span style="font-size:13px; color:#868e96; font-weight:700;">프로젝트 번호 #<%= p.getId() %></span>
            <span style="font-size:13px; color:#f59f00; font-weight:800;">★ <%= avgRating %> (<%= comments.size() %>건의 참여 의견)</span>
        </div>
        <h1 style="font-size:26px; font-weight:900; color:#212529; line-height:1.35; margin:0;">
            <%= p.getTitle() %>
        </h1>
    </div>

    <div class="detail-main-grid" style="display:grid; grid-template-columns:1fr 390px; gap:32px; align-items:start;">

        <!-- 좌측 컬럼: 5대 시그니처 탭 -->
        <div>
            <div style="position:relative; border-radius:16px; overflow:hidden; border:1px solid #e9ecef; margin-bottom:20px; background:#f8f9fa;">
                <img src="<%= p.getThumbnailUrl() %>" alt="<%= p.getTitle() %>" 
                     style="width:100%; max-height:480px; object-fit:cover; display:block;"
                     onerror="this.src='https://placehold.co/800x500/f1f3f5/adb5bd?text=S-M-L+Project';">
                <button type="button"
                        class="btn-wish <%= isWished ? "active" : "" %>"
                        onclick="toggleDetailWish(event, this, <%= p.getId() %>)"
                        title="찜하기"
                        style="position:absolute; right:16px; bottom:16px; width:44px; height:44px; border-radius:50%; border:none; background:rgba(255,255,255,0.92); box-shadow:0 4px 12px rgba(0,0,0,0.15); cursor:pointer; display:flex; align-items:center; justify-content:center; font-size:20px; color:<%= isWished ? "#ff4d4f" : "#495057" %>;">
                    <i class="<%= isWished ? "fa-solid" : "fa-regular" %> fa-heart"></i>
                </button>
            </div>

            <div style="background:#f8fffe; border:1.5px solid #96f2d7; border-radius:12px; padding:18px 20px; margin-bottom:24px;">
                <div style="font-size:12px; font-weight:900; color:#0ca678; margin-bottom:4px;">💡 프로젝트 핵심 포인트</div>
                <div style="font-size:14.5px; font-weight:700; color:#212529; line-height:1.55;">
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
                <button type="button" class="detail-tab-btn" id="dtab-btn-report" onclick="switchDetailTab('report')" style="color:#e03131;">
                    🚨 신고
                </button>
            </div>

            <!-- [탭 1] 스토리 -->
            <div class="detail-tab-pane active" id="dtab-pane-story">
                <div class="panel">
                    <h3>✨ 왜 이 프로젝트를 후원해야 할까요?</h3>
                    <p style="font-size:14.5px; color:#495057; line-height:1.8; margin-bottom:20px; white-space:pre-line;">
                        <% if (customStory != null && !customStory.trim().isEmpty()) { %>
                            <%= customStory %>
                        <% } else { %>
                            안녕하세요, 서포터 여러분! <strong><%= p.getMaker() %></strong>입니다.<br>
                            저희는 기존 시장의 유통 마진과 불필요한 거품을 걷어내고, 오직 제품의 본질과 성능에만 집중하여 이번 <strong>[<%= p.getTitle() %>]</strong> 프로젝트를 기획했습니다. 수개월간의 샘플 테스트와 서포터 사전 피드백을 거쳐 완성된 리워드를 S-M-L 단독 혜택가로 가장 먼저 경험해 보세요!
                        <% } %>
                    </p>

                    <div class="detail-feature-grid" style="display:grid; grid-template-columns:repeat(3, 1fr); gap:12px; margin-bottom:24px;">
                        <div style="background:#f8f9fa; padding:16px; border-radius:12px; text-align:center;">
                            <div style="font-size:22px; margin-bottom:6px;">🔬</div>
                            <div style="font-size:13px; font-weight:800; color:#212529;">엄격한 품질 검수</div>
                            <div style="font-size:11.5px; color:#868e96; margin-top:4px;">출고 전 전수 검수 진행</div>
                        </div>
                        <div style="background:#f8f9fa; padding:16px; border-radius:12px; text-align:center;">
                            <div style="font-size:22px; margin-bottom:6px;">🎁</div>
                            <div style="font-size:13px; font-weight:800; color:#212529;">단독 얼리버드 혜택</div>
                            <div style="font-size:11.5px; color:#868e96; margin-top:4px;">다구매 시 추가 할인 적용</div>
                        </div>
                        <div style="background:#f8f9fa; padding:16px; border-radius:12px; text-align:center;">
                            <div style="font-size:22px; margin-bottom:6px;">🛡️</div>
                            <div style="font-size:13px; font-weight:800; color:#212529;">100% 안심 보증</div>
                            <div style="font-size:11.5px; color:#868e96; margin-top:4px;">하자/지연 시 전액 환불</div>
                        </div>
                    </div>

                    <h3 style="margin-top:28px;">📋 전자상거래 상품정보 제공고시</h3>
                    <table class="spec-info-table">
                        <tr>
                            <th>품명 및 모델명</th>
                            <td><%= p.getTitle() %> (SML-<%= p.getId() %>)</td>
                        </tr>
                        <tr>
                            <th>카테고리 / 프로젝트 유형</th>
                            <td><%= p.getCategory() %> / <%= "PREORDER".equals(p.getProductType()) ? "프리오더" : "펀딩+" %></td>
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
                            <td><%= p.getMaker() %> 고객지원팀 & S-M-L 안심케어 센터 (1661-9056)</td>
                        </tr>
                    </table>
                </div>
            </div>

            <!-- [탭 2] 메이커 새소식 -->
            <div class="detail-tab-pane" id="dtab-pane-news">
                <div class="panel">
                    <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:16px;">
                        <h3 style="margin:0; border:none; padding:0;">📣 메이커 새소식 (총 <%= totalNewsCount %>건)</h3>
                        <span style="font-size:12px; color:#868e96; font-weight:700;">리워드 생산 현황 및 이벤트 공지</span>
                    </div>

                    <% for (String[] cn : customNewsList) { %>
                        <div class="news-item-card open">
                            <div class="news-item-header" onclick="this.parentElement.classList.toggle('open')">
                                <div>
                                    <span class="news-cat-tag"><%= cn[1] %></span>
                                    <strong style="font-size:14.5px; color:#212529;"><%= cn[2] %></strong>
                                </div>
                                <span style="font-size:12px; color:#868e96; white-space:nowrap;"><%= cn[4] %> <i class="fa-solid fa-chevron-down" style="margin-left:6px;"></i></span>
                            </div>
                            <div class="news-item-body" style="white-space:pre-line;"><%= cn[3] %></div>
                        </div>
                    <% } %>

                    <div class="news-item-card <%= customNewsList.isEmpty() ? "open" : "" %>">
                        <div class="news-item-header" onclick="this.parentElement.classList.toggle('open')">
                            <div>
                                <span class="news-cat-tag">🎁 이벤트</span>
                                <strong style="font-size:14.5px; color:#212529;">[100% 당첨] 72시간 내 펀딩 참여 + 응원 리뷰 작성 시 전용 사은품 증정!</strong>
                            </div>
                            <span style="font-size:12px; color:#868e96; white-space:nowrap;">2026-11-14 <i class="fa-solid fa-chevron-down" style="margin-left:6px;"></i></span>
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
                                <span class="news-cat-tag" style="background:#e7f5ff; color:#1971c2;">🏭 생산공지</span>
                                <strong style="font-size:14.5px; color:#212529;">[1차 검수 완료] 원자재 입고 및 본품 양산 라인 가동 현장을 공개합니다</strong>
                            </div>
                            <span style="font-size:12px; color:#868e96; white-space:nowrap;">2026-11-11 <i class="fa-solid fa-chevron-down" style="margin-left:6px;"></i></span>
                        </div>
                        <div class="news-item-body">
                            서포터님들께 약속드린 발송 일정(<strong><%= shipDate %></strong>)을 정확히 지키기 위해 현재 1차 원자재 검수 및 본품 생산 라인 가동을 완료했습니다. 불량률 0%를 목표로 전 직원이 꼼꼼하게 검수하여 안전하게 배송해 드리겠습니다!
                        </div>
                    </div>

                    <div class="news-item-card">
                        <div class="news-item-header" onclick="this.parentElement.classList.toggle('open')">
                            <div>
                                <span class="news-cat-tag" style="background:#fff3bf; color:#f08c00;">📢 안내사항</span>
                                <strong style="font-size:14.5px; color:#212529;">자주 묻는 리워드 수량 할인 및 배송지 변경 방법 안내</strong>
                            </div>
                            <span style="font-size:12px; color:#868e96; white-space:nowrap;">2026-11-08 <i class="fa-solid fa-chevron-down" style="margin-left:6px;"></i></span>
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

                    <form action="CommentAdd.wa" method="post" style="background:#f8f9fa; padding:16px; border-radius:12px; margin-bottom:20px; border:1px solid #e9ecef;">
                        <input type="hidden" name="id" value="<%= p.getId() %>">
                        <input type="hidden" name="product_id" value="<%= p.getId() %>">
                        <input type="hidden" name="productId" value="<%= p.getId() %>">
                        <div class="detail-comment-row" style="display:flex; gap:10px; margin-bottom:10px;">
                            <select name="rating" style="width:165px; margin:0; padding:9px 12px; font-weight:800; color:#f59f00;">
                                <option value="5">★★★★★ (5점 최고예요)</option>
                                <option value="4">★★★★☆ (4점 만족해요)</option>
                                <option value="3">★★★☆☆ (3점 보통이에요)</option>
                                <option value="2">★★☆☆☆ (2점 아쉬워요)</option>
                                <option value="1">★☆☆☆☆ (1점 별로예요)</option>
                            </select>
                            <input type="text" name="content" placeholder="메이커를 향한 응원 한마디나 리워드 후기를 남겨주세요!" required style="flex:1; margin:0;">
                            <button type="submit" style="padding:0 20px; background:#00c4c4; color:#fff; border:none; border-radius:8px; font-weight:800; cursor:pointer; white-space:nowrap;">
                                등록하기
                            </button>
                        </div>
                    </form>

                    <% if (comments.isEmpty()) { %>
                        <div style="text-align:center; padding:36px 0; color:#868e96; font-size:13.5px;">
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
                        <div style="padding:16px; border-bottom:<%= (childReplies != null && !childReplies.isEmpty()) ? "none" : "1px solid #f1f3f5" %>; display:flex; justify-content:space-between; align-items:flex-start; gap:12px;">
                            <div>
                                <div style="display:flex; align-items:center; gap:8px; margin-bottom:5px; flex-wrap:wrap;">
                                    <% if (isInq) { %>
                                        <span style="background:#495057; color:#fff; font-size:11px; font-weight:800; padding:2px 7px; border-radius:4px;">질문</span>
                                    <% } else { %>
                                        <span style="background:#fff3bf; color:#e67700; font-size:11px; font-weight:800; padding:2px 7px; border-radius:4px;">리뷰</span>
                                    <% } %>
                                    <strong style="font-size:13.5px; color:#212529;"><%= cWriterName %></strong>
                                    <% if (!isInq) { %>
                                        <span style="color:#f59f00; font-size:12.5px; font-weight:800;">
                                            <% for (int s = 0; s < cRating; s++) { %>★<% } %><% for (int s = cRating; s < 5; s++) { %>☆<% } %>
                                        </span>
                                    <% } %>
                                    <span style="font-size:11.5px; color:#adb5bd;"><%= cDate %></span>
                                </div>
                                <div style="font-size:13.5px; color:#495057; line-height:1.6;"><%= cContent %></div>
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
                            <div style="margin:0 0 10px 26px; padding:14px 16px; background:#f8f9fa; border-radius:8px; border-left:3px solid #3b82f6; display:flex; justify-content:space-between; align-items:flex-start; gap:12px;">
                                <div style="display:flex; align-items:flex-start; gap:10px;">
                                    <span style="color:#868e96; font-size:15px; font-weight:900; line-height:1.2;">↳</span>
                                    <div>
                                        <div style="display:flex; align-items:center; gap:8px; margin-bottom:4px; flex-wrap:wrap;">
                                            <span style="background:#3b82f6; color:#fff; font-size:10.5px; font-weight:800; padding:2px 7px; border-radius:4px;">답변</span>
                                            <strong style="font-size:13.5px; color:#212529;"><%= rWriterName %></strong>
                                            <span style="font-size:11.5px; color:#868e96;"><%= rDate %></span>
                                        </div>
                                        <div style="font-size:13.5px; color:#343a40; line-height:1.6;"><%= rContent %></div>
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
                    <div style="background:#f8fffe; border:1px solid #96f2d7; border-radius:12px; padding:16px 18px; margin-bottom:18px; font-size:13.5px; color:#212529; line-height:1.6;">
                        <strong style="color:#0ca678;">✔ 프로젝트 종료 전 언제든 100% 즉시 결제 취소 가능!</strong><br>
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
                    <h3 style="color:#e03131;">🚨 프로젝트 신고하기</h3>
                    <div style="background:#fff5f5; border:1px solid #ffc9c9; border-radius:12px; padding:14px 16px; margin-bottom:18px; font-size:13px; color:#c92a2a; line-height:1.6;">
                        허위·과장 광고, 타인 지식재산권 침해, 시중 유통 제품 재판매 등 운영 정책에 위반되는 프로젝트라면 아래 양식으로 신고해 주세요. 접수된 신고는 관리자가 확인 후 조치합니다.
                    </div>

                    <form action="Support.wa" method="post" onsubmit="return prepareReportSubmit()">
                        <input type="hidden" name="mode" value="write">
                        <input type="hidden" name="category" value="메이커/입점">
                        <input type="hidden" name="writer_name" value="<%= (sessionUserName != null && !sessionUserName.isEmpty()) ? sessionUserName : "익명서포터" %>">
                        <input type="hidden" name="is_secret" value="1">
                        <input type="hidden" name="title" id="reportFinalTitle" value="">

                        <label class="input-label">신고 사유 선택 *</label>
                        <select id="reportReasonSelect" class="input-field" style="margin-bottom:12px;">
                            <option value="허위·과장 광고 의심">허위·과장 광고 의심</option>
                            <option value="타사 제품 도용 / 지식재산권 침해">타사 제품 도용 / 지식재산권 침해</option>
                            <option value="시중 기존 유통 제품 재판매">시중 기존 유통 제품 재판매</option>
                            <option value="부적절한 콘텐츠 / 법령 위반">부적절한 콘텐츠 / 법령 위반</option>
                            <option value="기타 운영 정책 위반">기타 운영 정책 위반</option>
                        </select>

                        <label class="input-label">상세 신고 내용 *</label>
                        <textarea name="content" id="reportDetailText" class="input-field" rows="4"
                                  placeholder="신고 사유와 근거(링크, 상세 설명 등)를 구체적으로 작성해 주세요." required style="margin-bottom:14px;"></textarea>

                        <button type="submit" style="width:100%; padding:13px; background:#e03131; color:#fff; border:none; border-radius:10px; font-size:14px; font-weight:800; cursor:pointer;">
                            🚨 관리자 센터로 신고 접수하기
                        </button>
                    </form>
                </div>
            </div>
        </div>

        <!-- 우측 컬럼: 펀딩 현황 + 메이커 신뢰도 + 수량 선택 -->
        <aside style="position:sticky; top:24px;">

            <div class="panel" style="margin-bottom:16px;">
                <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:8px;">
                    <span style="font-size:13px; font-weight:800; color:#00c4c4;"><%= p.getRemainingDay() %>일 남음</span>
                    <span style="font-size:12px; color:#868e96;">목표금액 <%= nf.format(p.getTargetAmount()) %>원</span>
                </div>

                <div style="font-size:28px; font-weight:900; color:#212529; margin-bottom:4px;">
                    <%= nf.format(p.getTotalAmount()) %><span style="font-size:16px; font-weight:700;">원 달성</span>
                    <span style="font-size:18px; color:#00c4c4; margin-left:6px;"><%= nf.format(p.getAchievementRate()) %>%</span>
                </div>

                <div class="progress-bar" style="height:8px; margin:12px 0 14px;">
                    <div class="progress-fill" style="width:<%= barWidth %>%;"></div>
                </div>

                <div style="font-size:13.5px; color:#495057; margin-bottom:14px;">
                    현재 <strong style="color:#212529;"><%= nf.format(p.getSupporters()) %>명</strong>의 서포터가 함께하고 있습니다.
                </div>

                <div style="background:#f8f9fa; border:1px solid #e9ecef; border-radius:10px; padding:12px 14px; font-size:12px; color:#495057; line-height:1.7;">
                    <div style="display:flex; justify-content:space-between;"><span>📅 펀딩 마감일</span><strong><%= endDate %></strong></div>
                    <div style="display:flex; justify-content:space-between;"><span>🚚 리워드 예상 발송일</span><strong style="color:#0ca678;"><%= shipDate %> 순차 발송</strong></div>
                    <div style="display:flex; justify-content:space-between;"><span>📦 배송비</span><strong>전 옵션 무료배송</strong></div>
                </div>
            </div>

            <div class="maker-trust-card">
                <div style="display:flex; justify-content:space-between; align-items:center;">
                    <div style="display:flex; align-items:center; gap:10px;">
                        <div style="width:42px; height:42px; border-radius:50%; background:#e6fcf5; color:#0ca678; display:flex; justify-content:center; align-items:center; font-size:18px; font-weight:900;">
                            <%= p.getMaker() != null && !p.getMaker().isEmpty() ? p.getMaker().substring(0, 1) : "M" %>
                        </div>
                        <div>
                            <div style="font-size:11px; color:#00c4c4; font-weight:800;">VERIFIED MAKER</div>
                            <div style="font-size:15px; font-weight:900; color:#212529;"><%= p.getMaker() %></div>
                        </div>
                    </div>
                    <button type="button" onclick="openMakerInquiryModal()" style="padding:7px 12px; background:#f8f9fa; border:1px solid #ced4da; border-radius:8px; font-size:12px; font-weight:800; color:#495057; cursor:pointer;">
                        💬 1:1 문의
                    </button>
                </div>

                <div class="maker-trust-metrics">
                    <div>
                        <div style="font-size:11px; color:#868e96;">메이커 평점</div>
                        <div style="font-size:14px; font-weight:900; color:#212529; margin-top:2px;">⭐ <%= avgRating %></div>
                    </div>
                    <div style="border-left:1px solid #dee2e6; border-right:1px solid #dee2e6;">
                        <div style="font-size:11px; color:#868e96;">문의 응답률</div>
                        <div style="font-size:14px; font-weight:900; color:#0ca678; margin-top:2px;">99.2%</div>
                    </div>
                    <div>
                        <div style="font-size:11px; color:#868e96;">안심보증</div>
                        <div style="font-size:14px; font-weight:900; color:#1971c2; margin-top:2px;">인증완료</div>
                    </div>
                </div>
            </div>

            <div class="panel" style="margin-bottom:0;">
                <h3 style="margin-bottom:12px;">📦 수량 선택 (다구매 자동 할인)</h3>

                <div class="reward-option-card selected" id="qty-card-1" onclick="setDetailQty(1)">
                    <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:4px;">
                        <span style="font-size:16px; font-weight:900; color:#00c4c4;"><%= nf.format(unitPrice) %>원</span>
                        <span style="font-size:11px; font-weight:800; background:#f1f3f5; color:#495057; padding:2px 7px; border-radius:6px;">기본가</span>
                    </div>
                    <div style="font-size:13.5px; font-weight:800; color:#212529;">1개 구매</div>
                    <div style="font-size:12px; color:#868e96; margin-top:3px;">본품 1개 + 무료배송</div>
                </div>

                <div class="reward-option-card" id="qty-card-2" onclick="setDetailQty(2)">
                    <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:4px;">
                        <div>
                            <span style="font-size:16px; font-weight:900; color:#212529;"><%= nf.format(price2) %>원</span>
                            <span style="font-size:12px; color:#adb5bd; text-decoration:line-through; margin-left:4px;"><%= nf.format(unitPrice * 2) %>원</span>
                        </div>
                        <span style="font-size:11px; font-weight:800; background:#e6fcf5; color:#0ca678; padding:2px 7px; border-radius:6px;">1,000원 할인</span>
                    </div>
                    <div style="font-size:13.5px; font-weight:800; color:#212529;">2개 구매</div>
                    <div style="font-size:12px; color:#868e96; margin-top:3px;">본품 2개 + 1,000원 즉시 할인 + 무료배송</div>
                </div>

                <div class="reward-option-card" id="qty-card-3" onclick="setDetailQty(3)">
                    <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:4px;">
                        <div>
                            <span style="font-size:16px; font-weight:900; color:#212529;"><%= nf.format(price3) %>원</span>
                            <span style="font-size:12px; color:#adb5bd; text-decoration:line-through; margin-left:4px;"><%= nf.format(unitPrice * 3) %>원</span>
                        </div>
                        <span style="font-size:11px; font-weight:800; background:#fff3bf; color:#f08c00; padding:2px 7px; border-radius:6px;">2,000원 할인</span>
                    </div>
                    <div style="font-size:13.5px; font-weight:800; color:#212529;">3개 구매</div>
                    <div style="font-size:12px; color:#868e96; margin-top:3px;">본품 3개 + 2,000원 즉시 할인 + 무료배송</div>
                </div>

                <div style="display:flex; justify-content:space-between; align-items:center; background:#f8f9fa; padding:12px 14px; border-radius:10px; margin:14px 0;">
                    <span style="font-size:13px; font-weight:800; color:#495057;">직접 수량 조절</span>
                    <div style="display:flex; align-items:center; gap:10px;">
                        <button type="button" onclick="changeDetailQty(-1)" style="width:28px; height:28px; border-radius:6px; border:1px solid #ced4da; background:#fff; font-weight:900; cursor:pointer;">-</button>
                        <strong id="detailQtyText" style="font-size:14.5px; min-width:20px; text-align:center;">1</strong>
                        <button type="button" onclick="changeDetailQty(1)" style="width:28px; height:28px; border-radius:6px; border:1px solid #ced4da; background:#fff; font-weight:900; cursor:pointer;">+</button>
                    </div>
                </div>

                <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:4px;">
                    <span style="font-size:13.5px; font-weight:800; color:#212529;">총 펀딩 결제 예정 금액</span>
                    <strong id="detailTotalPriceText" style="font-size:22px; font-weight:900; color:#00c4c4;"><%= nf.format(unitPrice) %>원</strong>
                </div>
                <div id="detailDiscountInfo" style="text-align:right; font-size:12px; font-weight:700; color:#0ca678; margin-bottom:14px; min-height:16px;"></div>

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
                    <button type="submit" class="btn-pay" style="margin-bottom:8px;">
                        🚀 지금 펀딩 참여하기
                    </button>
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
                    <button type="submit" style="width:100%; padding:13px; background:#fff; color:#212529; border:1.5px solid #212529; border-radius:10px; font-size:14px; font-weight:800; cursor:pointer;">
                        🛒 장바구니 담기
                    </button>
                </form>
            </div>

        </aside>

    </div>

    <% if (!relatedList.isEmpty()) { %>
    <div style="margin-top:50px; padding-top:30px; border-top:1px solid #e9ecef;">
        <h3 style="font-size:20px; font-weight:900; color:#212529; margin-bottom:16px;">
            🔥 서포터님이 좋아할 만한 연관 프로젝트
        </h3>
        <div class="detail-related-grid" style="display:grid; grid-template-columns:repeat(4, 1fr); gap:18px;">
            <% for (int i = 0; i < Math.min(4, relatedList.size()); i++) { 
                ProductDTO rp = relatedList.get(i);
            %>
                <a href="Detail.wa?id=<%= rp.getId() %>" class="card" style="text-decoration:none; color:inherit;">
                    <div class="thumb-box">
                        <span class="badge-type"><%= "PREORDER".equals(rp.getProductType()) ? "프리오더" : "펀딩+" %></span>
                        <img src="<%= rp.getThumbnailUrl() %>" onerror="this.src='https://placehold.co/400x300/f1f3f5/adb5bd?text=S-M-L';">
                    </div>
                    <div class="card-body">
                        <div class="maker-name"><%= rp.getMaker() %> · <%= rp.getCategory() %></div>
                        <div class="card-title"><%= rp.getTitle() %></div>
                        <div style="margin-top:8px; font-size:13px; font-weight:800; color:#00c4c4;">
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
    <div class="modal-box" style="max-width:440px;">
        <button type="button" class="modal-close" onclick="closeMakerInquiryModal()">&times;</button>
        <h3 style="font-size:18px; font-weight:900; margin-bottom:6px;">💬 메이커에게 1:1 문의하기</h3>
        <p style="font-size:12.5px; color:#868e96; margin-bottom:16px;">
            <strong><%= p.getMaker() %></strong> 메이커에게 리워드 구성이나 일정에 대해 궁금한 점을 남겨주세요.
        </p>
        <form action="CommentAdd.wa" method="post" onsubmit="prepareInquiryText()">
            <input type="hidden" name="id" value="<%= p.getId() %>">
            <input type="hidden" name="product_id" value="<%= p.getId() %>">
            <input type="hidden" name="productId" value="<%= p.getId() %>">
            <input type="hidden" name="rating" value="5">
            <input type="hidden" name="content" id="finalInquiryContent">

            <label class="input-label">문의 유형</label>
            <select id="inqTypeSelect" class="input-field" style="margin-bottom:12px;">
                <option value="리워드/옵션">🎁 리워드 구성 및 옵션 문의</option>
                <option value="배송/일정">🚚 발송 일정 및 배송 문의</option>
                <option value="교환/AS">🛡️ 교환·펀딩금 반환·A/S 문의</option>
            </select>

            <label class="input-label">문의 내용 *</label>
            <textarea id="inqRawText" class="input-field" rows="4" placeholder="궁금하신 내용을 입력해 주세요." required></textarea>

            <button type="submit" class="btn-login" style="margin-top:12px;">문의 등록하기</button>
        </form>
    </div>
</div>

<%@ include file="wadiz_footer.jsp" %>

<script>
const BASE_UNIT_PRICE = <%= unitPrice %>;
let selectedQty = 1;

window.addEventListener('DOMContentLoaded', () => {
    try {
        const key = 'sml_recent_projects';
        let list = JSON.parse(localStorage.getItem(key) || '[]');
        const currentItem = {
            id: <%= p.getId() %>,
            title: "<%= p.getTitle().replace("\"", "\\\"").replace("\n", " ") %>",
            thumb: "<%= p.getThumbnailUrl() != null ? p.getThumbnailUrl().replace("\"", "\\\"") : "" %>"
        };
        list = list.filter(x => x.id !== currentItem.id);
        list.unshift(currentItem);
        if (list.length > 5) list = list.slice(0, 5);
        localStorage.setItem(key, JSON.stringify(list));
    } catch (e) {}

    if (window.location.hash === '#community') {
        switchDetailTab('community');
    }
});

function switchDetailTab(tabName) {
    document.querySelectorAll('.detail-tab-btn').forEach(b => b.classList.remove('active'));
    document.querySelectorAll('.detail-tab-pane').forEach(p => p.classList.remove('active'));

    const btn = document.getElementById('dtab-btn-' + tabName);
    const pane = document.getElementById('dtab-pane-' + tabName);
    if (btn && pane) {
        btn.classList.add('active');
        pane.classList.add('active');
    }
}

function setDetailQty(qty) {
    selectedQty = Math.max(1, qty);
    document.getElementById('detailQtyText').textContent = selectedQty;

    document.querySelectorAll('.reward-option-card').forEach(c => c.classList.remove('selected'));
    const matchCard = document.getElementById('qty-card-' + selectedQty);
    if (matchCard) matchCard.classList.add('selected');

    updateTotalPriceDisplay();
}

function changeDetailQty(delta) {
    setDetailQty(selectedQty + delta);
}

function updateTotalPriceDisplay() {
    const discount = Math.max(0, (selectedQty - 1) * 1000);
    const total = Math.max(0, (BASE_UNIT_PRICE * selectedQty) - discount);
    const rewardTitle = discount > 0
        ? '본품 ' + selectedQty + '개 (' + discount.toLocaleString() + '원 할인)'
        : '본품 1개 (기본가)';

    document.getElementById('detailTotalPriceText').textContent = total.toLocaleString() + '원';
    document.getElementById('detailDiscountInfo').textContent = discount > 0
        ? '🎉 다구매 혜택 ' + discount.toLocaleString() + '원 할인 적용됨'
        : '';

    document.getElementById('formRewardName').value = rewardTitle;
    document.getElementById('formRewardName2').value = rewardTitle;
    document.getElementById('formUnitPrice').value = total;
    document.getElementById('formUnitPrice2').value = total;
    document.getElementById('formQuantity').value = selectedQty;
    document.getElementById('formTotalAmount').value = total;
    document.getElementById('formTotalAmount2').value = total;

    document.getElementById('cartRewardName').value = rewardTitle;
    document.getElementById('cartRewardName2').value = rewardTitle;
    document.getElementById('cartUnitPrice').value = total;
    document.getElementById('cartUnitPrice2').value = total;
    document.getElementById('cartQuantity').value = selectedQty;
}

function prepareReportSubmit() {
    const reason = document.getElementById('reportReasonSelect').value;
    document.getElementById('reportFinalTitle').value = '[프로젝트 신고 #' + <%= p.getId() %> + '] ' + reason;
    return confirm('이 프로젝트를 관리자에게 신고 접수하시겠습니까?');
}

function openMakerInquiryModal() {
    document.getElementById('makerInquiryModal').classList.add('active');
}
function closeMakerInquiryModal() {
    document.getElementById('makerInquiryModal').classList.remove('active');
}
function prepareInquiryText() {
    const type = document.getElementById('inqTypeSelect').value;
    const raw = document.getElementById('inqRawText').value.trim();
    document.getElementById('finalInquiryContent').value = '[문의/' + type + '] ' + raw;
}

function toggleDetailWish(event, btn, productId) {
    event.stopPropagation();
    event.preventDefault();

    btn.classList.toggle('active');
    const icon = btn.querySelector('i');
    if (btn.classList.contains('active')) {
        icon.className = 'fa-solid fa-heart';
        btn.style.color = '#ff4d4f';
    } else {
        icon.className = 'fa-regular fa-heart';
        btn.style.color = '#495057';
    }

    fetch('Wish.wa?mode=toggle&ajax=1&product_id=' + productId, {
        method: 'POST'
    })
    .then(response => response.text())
    .then(data => console.log("상세페이지 찜 DB 동기화 성공:", data))
    .catch(error => console.error("상세페이지 찜 DB 동기화 에러:", error));
}
</script>
</body>

<style>
@media screen and (max-width: 768px) {
    .container {
        width: 100% !important;
        max-width: 100% !important;
        padding: 0 14px !important;
        margin-top: 16px !important;
        box-sizing: border-box !important;
    }

    .container h1 {
        font-size: 20px !important;
        line-height: 1.4 !important;
        word-break: keep-all;
    }

    .detail-main-grid {
        grid-template-columns: 1fr !important;
        gap: 20px !important;
    }

    .detail-main-grid > div,
    .detail-main-grid > aside {
        min-width: 0 !important;
        width: 100% !important;
        max-width: 100% !important;
        position: static !important;
    }

    .detail-main-grid img {
        width: 100% !important;
        max-width: 100% !important;
        height: auto !important;
        max-height: 320px !important;
    }

    .detail-tab-nav {
        display: flex !important;
        overflow-x: auto !important;
        white-space: nowrap !important;
        -webkit-overflow-scrolling: touch;
        gap: 2px !important;
        scrollbar-width: none;
    }
    .detail-tab-nav::-webkit-scrollbar {
        display: none;
    }
    .detail-tab-btn {
        padding: 12px 12px !important;
        font-size: 13.5px !important;
        flex-shrink: 0 !important;
    }

    .panel {
        padding: 18px 14px !important;
    }
    .detail-feature-grid {
        grid-template-columns: 1fr !important;
        gap: 10px !important;
    }

    .spec-info-table {
        display: table !important;
        width: 100% !important;
        white-space: normal !important;
        table-layout: fixed;
    }
    .spec-info-table th {
        width: 34% !important;
        padding: 10px 8px !important;
        font-size: 12px !important;
        word-break: keep-all;
    }
    .spec-info-table td {
        padding: 10px 8px !important;
        font-size: 12.5px !important;
        word-break: break-word;
    }

    .detail-comment-row {
        flex-direction: column !important;
        gap: 8px !important;
    }
    .detail-comment-row select,
    .detail-comment-row input,
    .detail-comment-row button {
        width: 100% !important;
        padding: 10px 12px !important;
        box-sizing: border-box !important;
    }

    .detail-related-grid {
        grid-template-columns: repeat(2, minmax(0, 1fr)) !important;
        gap: 12px !important;
    }
}
</style>
</html>