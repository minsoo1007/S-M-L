<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.text.NumberFormat, wadiz.product.dto.ProductDTO" %>
<%
    request.setCharacterEncoding("UTF-8");

    // Controller(WadizMakerAction)를 거치지 않고 직접 접속한 경우 Maker.wa로 이동
    List<ProductDTO> myProjects = (List<ProductDTO>) request.getAttribute("myProjects");
    if (myProjects == null) {
        response.sendRedirect("Maker.wa");
        return;
    }

    String defaultMakerName = (String) request.getAttribute("defaultMakerName");
    if (defaultMakerName == null || defaultMakerName.trim().isEmpty()) {
        defaultMakerName = "공식메이커";
    }

    String msg = "1".equals(request.getParameter("added")) 
        ? "신규 프로젝트가 성공적으로 제출되었습니다! 관리자 심사 승인 후 메인 페이지에 노출됩니다." : null;
    NumberFormat nf = NumberFormat.getInstance();

    // 관리자 여부 판별
    Map<String, String> loginUser = (Map<String, String>) session.getAttribute("loginUser");
    String sessionUserName = (String) session.getAttribute("user_name");
    String sessionUserId = (String) session.getAttribute("user_id");
    String sessionUserRole = (String) session.getAttribute("role");

    if (loginUser != null) {
        if (sessionUserName == null) sessionUserName = loginUser.get("name");
        if (sessionUserId == null) sessionUserId = loginUser.get("userId") != null ? loginUser.get("userId") : loginUser.get("id");
        if (sessionUserRole == null) sessionUserRole = loginUser.get("role");
    }

    boolean isAdmin = "admin".equalsIgnoreCase(sessionUserId) 
                   || "ADMIN".equalsIgnoreCase(sessionUserRole) 
                   || "관리자".equals(sessionUserName);

    // 내 프로젝트 누적 통계 계산
    long myTotalFunded = 0;
    int myTotalSupporters = 0;
    for (ProductDTO p : myProjects) {
        myTotalFunded += p.getTotalAmount();
        myTotalSupporters += p.getSupporters();
    }
%>
<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>메이커 스튜디오 - S-M-L</title>
    <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css" />
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/wadiz_style.css?v=3">
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/maker.css?v=4">
    <script src="<%= request.getContextPath() %>/js/wadiz_order_images.js?v=1"></script>
</head>
<body class="wadiz-maker-page">
<header class="header-maker">
    <div class="inner maker-create-header-width">
        <div class="maker-create-brand">
            <i class="fa-solid fa-hammer maker-create-brand-icon"></i>
            <span>S-M-L MAKER STUDIO <span class="maker-create-brand-caption">(판매자 센터)</span></span>
        </div>
        <div class="maker-create-header-links">
            <% if (isAdmin) { %>
                <a href="Admin.wa" class="maker-create-admin-link">⚙️ 관리자 페이지로 가서 승인하기 →</a>
            <% } %>
            <a href="MyPage.wa" class="maker-create-mypage-link">마이페이지</a>
            <a href="Main.wa" class="maker-create-home-link">← 메인 스토어로</a>
        </div>
    </div>
</header>

<div class="maker-container maker-create-content-width">
    
    <!-- ===================================================================
         왼쪽 컬럼: 신규 프로젝트 등록 폼 + 파일 업로드 지원
         =================================================================== -->
    <div class="panel maker-create-panel">
        <div class="maker-create-form-heading">
            <h3 class="maker-create-heading-title">📝 새 펀딩 프로젝트 개설 신청</h3>
            <span class="maker-create-realtime-badge">우측 실시간 미리보기 연동</span>
        </div>

        <!-- 빠른 입력 샘플 프리셋 바 -->
        <div class="maker-create-presets">
            <div class="maker-create-preset-caption">
                ⚡ 빠른 양식 자동완성 (클릭 시 샘플 데이터가 채워집니다)
            </div>
            <div class="maker-create-preset-group">
                <button type="button" data-maker-action="preset" data-maker-preset="tech" class="maker-create-preset-button">💻 스마트 가전 샘플</button>
                <button type="button" data-maker-action="preset" data-maker-preset="beauty" class="maker-create-preset-button">✨ 스킨케어 샘플</button>
                <button type="button" data-maker-action="preset" data-maker-preset="food" class="maker-create-preset-button">🍰 디저트·간식 샘플</button>
            </div>
        </div>

        <% if (msg != null) { %>
            <div class="maker-create-success-message"><%= msg %></div>
        <% } %>

        <form action="MakerAddAction.wa" method="post" data-maker-action="submit">
            <!-- 실제 서버로 전송되는 최종 썸네일 값 (URL 또는 업로드된 이미지 데이터) -->
            <input type="hidden" name="thumbnailUrl" id="final_thumb_data" value="https://cdn-funding-public.wadiz.io/studio/images/2026/10/12/c944a522-b96f-4e50-b4dc-ff0e2ef5a8df.jpeg">

            <label>프로젝트 제목 *</label>
            <input type="text" name="title" id="mk_title" placeholder="예: [와디즈 단독] 초경량 무선 청소기" data-maker-preview="input" required>

            <div class="maker-create-form-grid">
                <div>
                    <label>카테고리</label>
                    <select name="category" id="mk_category" data-maker-preview="change">
                        <option value="생활가전">생활가전</option>
                        <option value="스킨케어">스킨케어</option>
                        <option value="주방">주방</option>
                        <option value="의류">의류</option>
                        <option value="디저트·간식">디저트·간식</option>
                        <option value="패션소품">패션소품</option>
                        <option value="스포츠·아웃도어">스포츠·아웃도어</option>
                    </select>
                </div>
            </div>

            <div class="maker-create-form-grid">
                <div>
                    <label>메이커(브랜드)명</label>
                    <input type="text" name="makerName" id="mk_maker" value="<%= defaultMakerName %>" data-maker-preview="input" required>
                </div>
                <div>
                    <label>펀딩 진행 일수</label>
                    <input type="number" name="remainingDay" id="mk_days" value="30" min="1" max="90" data-maker-preview="input" required>
                </div>
            </div>

            <div class="maker-create-form-grid">
                <div>
                    <label for="mk_target">목표 펀딩 금액 (원) *</label>
                    <input type="text" name="targetAmount" id="mk_target" value="5,000,000" inputmode="numeric"
                           data-maker-money data-min="10000" data-step="10000" data-max="9007199254740991"
                           aria-describedby="mk_target_hint" required>
                    <small id="mk_target_hint" class="maker-create-money-hint">10,000원 단위로 입력</small>
                </div>
                <div>
                    <label for="mk_price">개당 리워드 가격 (원) *</label>
                    <input type="text" name="price" id="mk_price" value="25,000" inputmode="numeric"
                           data-maker-money data-min="1000" data-step="100" data-max="2147483647"
                           aria-describedby="mk_price_hint" required>
                    <small id="mk_price_hint" class="maker-create-money-hint">100원 단위로 입력 (최소 1,000원)</small>
                </div>
            </div>
			
            <!-- 1) 기존 URL 입력창 -->
            <label>대표 썸네일 이미지 URL</label>
            <input type="text" id="mk_thumb_url" value="https://cdn-funding-public.wadiz.io/studio/images/2026/10/12/c944a522-b96f-4e50-b4dc-ff0e2ef5a8df.jpeg" placeholder="이미지 주소(URL)를 입력하거나 아래에서 파일을 업로드하세요" data-maker-action="url">

            <!-- 2) 신규 추가: 사진 파일 직접 업로드 박스 -->
            <label class="maker-create-image-label">
                <span>📁 또는 내 PC에서 사진 파일 업로드</span>
                <span class="maker-create-image-hint">JPG, PNG, WEBP 지원</span>
            </label>
            <div id="fileDropZone" data-maker-action="file-open"
                 class="maker-create-drop-zone">
                <input type="file" id="mk_file_input" accept="image/*" class="maker-create-file-input" data-maker-action="file-select">
                
                <div id="fileUploadPrompt">
                    <i class="fa-solid fa-cloud-arrow-up maker-create-upload-icon"></i>
                    <div class="maker-create-upload-title">클릭하여 내 컴퓨터에서 사진 선택 (또는 여기로 파일 드래그)</div>
                    <div class="maker-create-upload-hint">파일을 첨부하면 위 URL 대신 첨부한 사진이 대표 썸네일로 적용됩니다.</div>
                </div>

                <!-- 파일이 선택되었을 때 표시되는 상태 바 -->
                <div id="fileAttachedInfo" class="maker-create-attached-info">
                    <div class="maker-create-attached-label">
                        <i class="fa-solid fa-circle-check"></i>
                        <span id="attachedFileName" class="maker-create-attached-filename">image.jpg</span>
                    </div>
                    <button type="button" data-maker-action="file-clear" class="maker-create-remove-file">
                        ✕ 파일 취소
                    </button>
                </div>
            </div>

            <label>핵심 스토리 요약 설명</label>
            <textarea name="coreMessage" id="mk_desc" placeholder="서포터들에게 보여줄 제품의 핵심 특장점을 입력하세요." data-maker-preview="input" required></textarea>

            <button type="submit" class="btn-submit maker-create-submit-button">심사 제출하기 (PENDING 상태로 등록)</button>
        </form>
    </div>

    <!-- ===================================================================
         오른쪽 컬럼: 실시간 미리보기 + 정산 시뮬레이터 + 내 프로젝트 현황 + 프로세스
         =================================================================== -->
    <div class="maker-create-side-column">

        <!-- 1. 실시간 메인 스토어 노출 미리보기 & 정산 시뮬레이터 -->
        <div class="panel maker-create-panel">
            <h3 class="maker-create-preview-heading">👀 실시간 스토어 카드 미리보기 & 예상 정산액</h3>
            
            <div class="maker-create-preview-grid">
                <!-- 왼쪽: 실제 메인 페이지 카드 미리보기 -->
                <div class="card maker-create-preview-card">
                    <div class="thumb-box">
                        <span class="badge-type">펀딩+</span>
                        <img id="prev_img" src="https://cdn-funding-public.wadiz.io/studio/images/2026/10/12/c944a522-b96f-4e50-b4dc-ff0e2ef5a8df.jpeg" alt="미리보기" data-fallback-src="https://placehold.co/400x300/f1f3f5/adb5bd?text=Image+Preview">
                    </div>
                    <div class="card-body maker-create-preview-card-body">
                        <div class="maker-name" id="prev_maker"><%= defaultMakerName %> · 생활가전</div>
                        <div class="card-title maker-create-preview-title" id="prev_title">제목을 입력하면 여기에 실시간으로 표시됩니다</div>
                        <div class="card-stats">
                            <div class="progress-bar"><div class="progress-fill maker-create-preview-progress"></div></div>
                            <div class="stat-details maker-create-preview-stats">
                                <div><span class="rate">100%</span><span class="amount" id="prev_target_card">5,000,000원</span></div>
                                <span class="d-day" id="prev_days">30일 남음</span>
                            </div>
                        </div>
                    </div>
                </div>

                <!-- 오른쪽: 목표 금액 달성 시 예상 실수령액 계산기 -->
                <div class="maker-create-fee-box">
                    <div>
                        <div class="maker-create-fee-title">
                            💰 목표 100% 달성 시 정산 시뮬레이션
                        </div>
                        <div class="maker-create-fee-row">
                            <span class="maker-create-fee-label">목표 모집 금액</span>
                            <strong id="calc_target">5,000,000원</strong>
                        </div>
                        <div class="maker-create-fee-row">
                            <span class="maker-create-fee-label">S-M-L 중개 수수료 (5%)</span>
                            <span id="calc_platform_fee" class="maker-create-fee-deduction">-250,000원</span>
                        </div>
                        <div class="maker-create-fee-row">
                            <span class="maker-create-fee-label">PG 결제대행 수수료 (3%)</span>
                            <span id="calc_pg_fee" class="maker-create-fee-deduction">-150,000원</span>
                        </div>
                    </div>

                    <div class="maker-create-payout-box">
                        <div class="maker-create-payout-label">메이커 예상 실수령 정산액 (92%)</div>
                        <div id="calc_net_payout" class="maker-create-payout-amount">4,600,000원</div>
                    </div>
                </div>
            </div>
        </div>

        <!-- 2. 내가 등록한 프로젝트 심사 및 펀딩 현황 -->
        <div class="panel maker-create-panel">
            <div class="maker-create-projects-heading">
                <h3 class="maker-create-heading-title">📊 내 프로젝트 심사 및 펀딩 현황 (<%= myProjects.size() %>건)</h3>
                <span class="maker-create-projects-count">
                    누적 모금액 <%= nf.format(myTotalFunded) %>원 (<%= myTotalSupporters %>명 참여)
                </span>
            </div>

            <% if (myProjects.isEmpty()) { %>
                <div class="maker-create-projects-empty">
                    <div class="maker-create-empty-icon">🚀</div>
                    <div class="maker-create-empty-title">
                        아직 개설 신청한 프로젝트가 없습니다.
                    </div>
                    <p class="maker-create-empty-description">
                        왼쪽 양식을 작성하거나 <strong>[빠른 양식 자동완성]</strong> 버튼을 눌러<br>첫 번째 크라우드펀딩 프로젝트를 심사 제출해 보세요!
                    </p>
                </div>
            <% } else { 
                for (ProductDTO p : myProjects) {
                    String projectStatus = p.getStatus();
                    boolean showStatusNotice = "PENDING".equals(projectStatus)
                            || "REJECTED".equals(projectStatus) || "CANCELED".equals(projectStatus);
                %>
                <div class="maker-create-project-row">
                    <img src="<%= p.getThumbnailUrl() %>" class="maker-create-project-thumbnail" data-fallback-src="https://placehold.co/150x120/f1f3f5/adb5bd?text=S-M-L">
                    <div class="maker-create-project-info">
                        <div class="maker-create-project-meta">
                            <span class="status-badge <%= p.getStatus() %>"><%= p.getStatus() %></span>
                            <span class="maker-create-project-category">ID: #<%= p.getId() %> · <%= p.getRemainingDay() %>일 남음</span>
                        </div>
                        <% if (showStatusNotice) { %>
                            <button type="button" class="maker-create-project-link maker-create-project-notice"
                                    data-maker-action="project-status" data-project-status="<%= projectStatus %>">
                                <%= p.getTitle() %>
                            </button>
                        <% } else { %>
                            <a href="Detail.wa?id=<%= p.getId() %>" class="maker-create-project-link">
                                <%= p.getTitle() %>
                            </a>
                        <% } %>
                        <div class="maker-create-project-state">
                            누적 <%= nf.format(p.getTotalAmount()) %>원 (<%= p.getAchievementRate() %>%) · 서포터 <%= p.getSupporters() %>명
                        </div>
                    </div>
                </div>
            <%  }
               } %>
        </div>

        <!-- 3. 메이커 심사 및 오픈 프로세스 안내 -->
        <div class="panel maker-create-guide-panel">
            <h3 class="maker-create-guide-heading">💡 S-M-L 프로젝트 오픈 및 심사 프로세스</h3>
            <div class="maker-create-guide-grid">
                <div class="maker-create-guide-step">
                    <div class="maker-create-guide-number">STEP 1</div>
                    <strong class="maker-create-guide-title">프로젝트 제출</strong>
                    <span class="maker-create-guide-description">PENDING 대기 등록</span>
                </div>
                <div class="maker-create-guide-step">
                    <div class="maker-create-guide-number">STEP 2</div>
                    <strong class="maker-create-guide-title">관리자 심사</strong>
                    <span class="maker-create-guide-description">요건 및 펀딩+ 검수</span>
                </div>
                <div class="maker-create-guide-step">
                    <div class="maker-create-guide-number">STEP 3</div>
                    <strong class="maker-create-guide-title">스토어 오픈</strong>
                    <span class="maker-create-guide-description">APPROVED 즉시 노출</span>
                </div>
                <div class="maker-create-guide-step">
                    <div class="maker-create-guide-number">STEP 4</div>
                    <strong class="maker-create-guide-title">모금 및 정산</strong>
                    <span class="maker-create-guide-description">종료 후 7일 내 정산</span>
                </div>
            </div>
        </div>

    </div>
</div>

<%@ include file="wadiz_footer.jsp" %>

<script src="<%= request.getContextPath() %>/js/wadiz_maker.js?v=4"></script>
</body>
</html>
