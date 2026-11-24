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
    <title>메이커 스튜디오 - S-M-L</title>
    <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css" />
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <link rel="stylesheet" href="wadiz_style.css?v=3">
</head>
<body>
<header class="header-maker">
    <div class="inner" style="max-width:1180px;">
        <div style="font-size:20px; font-weight:900; display:flex; align-items:center; gap:10px;">
            <i class="fa-solid fa-hammer" style="color:#00c4c4;"></i>
            <span>S-M-L MAKER STUDIO <span style="font-size:14px; font-weight:600; color:#adb5bd;">(판매자 센터)</span></span>
        </div>
        <div style="display:flex; gap:16px; align-items:center;">
            <% if (isAdmin) { %>
                <a href="Admin.wa" style="color:#00c4c4; text-decoration:none; font-weight:800; font-size:14px;">⚙️ 관리자 페이지로 가서 승인하기 →</a>
            <% } %>
            <a href="MyPage.wa" style="color:#dee2e6; text-decoration:none; font-weight:700; font-size:14px;">마이페이지</a>
            <a href="Main.wa" style="color:#fff; text-decoration:none; font-weight:700; font-size:14px;">← 메인 스토어로</a>
        </div>
    </div>
</header>

<div class="maker-container" style="max-width:1180px; align-items:start;">
    
    <!-- ===================================================================
         왼쪽 컬럼: 신규 프로젝트 등록 폼 + 파일 업로드 지원
         =================================================================== -->
    <div class="panel" style="margin-bottom:0;">
        <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:12px;">
            <h3 style="margin-bottom:0;">📝 새 펀딩 프로젝트 개설 신청</h3>
            <span style="font-size:12px; background:#e6fcf5; color:#0ca678; padding:4px 8px; border-radius:6px; font-weight:800;">우측 실시간 미리보기 연동</span>
        </div>

        <!-- 빠른 입력 샘플 프리셋 바 -->
        <div style="background:#f8f9fa; border:1px solid #e9ecef; border-radius:10px; padding:10px 12px; margin-bottom:14px;">
            <div style="font-size:12px; font-weight:700; color:#495057; margin-bottom:6px;">
                ⚡ 빠른 양식 자동완성 (클릭 시 샘플 데이터가 채워집니다)
            </div>
            <div style="display:flex; gap:6px; flex-wrap:wrap;">
                <button type="button" onclick="applyPreset('tech')" style="padding:5px 10px; border:1px solid #ced4da; background:#fff; border-radius:6px; font-size:12px; font-weight:700; cursor:pointer; color:#495057;">💻 스마트 가전 샘플</button>
                <button type="button" onclick="applyPreset('beauty')" style="padding:5px 10px; border:1px solid #ced4da; background:#fff; border-radius:6px; font-size:12px; font-weight:700; cursor:pointer; color:#495057;">✨ 스킨케어 샘플</button>
                <button type="button" onclick="applyPreset('food')" style="padding:5px 10px; border:1px solid #ced4da; background:#fff; border-radius:6px; font-size:12px; font-weight:700; cursor:pointer; color:#495057;">🍰 디저트·간식 샘플</button>
            </div>
        </div>

        <% if (msg != null) { %>
            <div style="background:#d3f9d8; color:#2b8a3e; padding:12px; border-radius:8px; margin-bottom:14px; font-size:13px; font-weight:700;"><%= msg %></div>
        <% } %>

        <form action="MakerAddAction.wa" method="post" onsubmit="return prepareMakerSubmit()">
            <!-- 실제 서버로 전송되는 최종 썸네일 값 (URL 또는 업로드된 이미지 데이터) -->
            <input type="hidden" name="thumbnailUrl" id="final_thumb_data" value="https://cdn-funding-public.wadiz.io/studio/images/2026/10/12/c944a522-b96f-4e50-b4dc-ff0e2ef5a8df.jpeg">

            <label>프로젝트 제목 *</label>
            <input type="text" name="title" id="mk_title" placeholder="예: [와디즈 단독] 초경량 무선 청소기" oninput="updateMakerPreview()" required>

            <div style="display:grid; grid-template-columns: 1fr 1fr; gap:10px;">
                <div>
                    <label>카테고리</label>
                    <select name="category" id="mk_category" onchange="updateMakerPreview()">
                        <option value="생활가전">생활가전</option>
                        <option value="스킨케어">스킨케어</option>
                        <option value="주방">주방</option>
                        <option value="의류">의류</option>
                        <option value="디저트·간식">디저트·간식</option>
                        <option value="패션소품">패션소품</option>
                        <option value="스포츠·아웃도어">스포츠·아웃도어</option>
                    </select>
                </div>
                <div>
                    <label>프로젝트 유형</label>
                    <select name="productType" id="mk_type" onchange="updateMakerPreview()">
                        <option value="REWARD">Funding+ (펀딩+)</option>
                        <option value="PREORDER">PREORDER (프리오더)</option>
                    </select>
                </div>
            </div>

            <div style="display:grid; grid-template-columns: 1fr 1fr; gap:10px;">
                <div>
                    <label>메이커(브랜드)명</label>
                    <input type="text" name="makerName" id="mk_maker" value="<%= defaultMakerName %>" oninput="updateMakerPreview()" required>
                </div>
                <div>
                    <label>펀딩 진행 일수</label>
                    <input type="number" name="remainingDay" id="mk_days" value="30" min="1" max="90" oninput="updateMakerPreview()" required>
                </div>
            </div>

            <div style="display:grid; grid-template-columns: 1fr 1fr; gap:10px;">
                <div>
                    <label>목표 펀딩 금액 (원) *</label>
                    <input type="number" name="targetAmount" id="mk_target" value="5000000" step="100000" oninput="updateMakerPreview()" required>
                </div>
                <div>
                    <label>개당 리워드 가격 (원) *</label>
                    <input type="number" name="price" id="mk_price" value="25000" min="1000" step="1000" oninput="updateMakerPreview()" required>
                </div>
            </div>
			
            <!-- 1) 기존 URL 입력창 -->
            <label>대표 썸네일 이미지 URL</label>
            <input type="text" id="mk_thumb_url" value="https://cdn-funding-public.wadiz.io/studio/images/2026/10/12/c944a522-b96f-4e50-b4dc-ff0e2ef5a8df.jpeg" placeholder="이미지 주소(URL)를 입력하거나 아래에서 파일을 업로드하세요" oninput="onUrlInput()">

            <!-- 2) 신규 추가: 사진 파일 직접 업로드 박스 -->
            <label style="display:flex; justify-content:space-between; align-items:center; margin-top:10px;">
                <span>📁 또는 내 PC에서 사진 파일 업로드</span>
                <span style="font-size:11.5px; color:#868e96; font-weight:500;">JPG, PNG, WEBP 지원</span>
            </label>
            <div id="fileDropZone" onclick="document.getElementById('mk_file_input').click()" 
                 style="border:1.5px dashed #00c4c4; background:#f8fffe; border-radius:10px; padding:14px; text-align:center; cursor:pointer; transition:all 0.2s;">
                <input type="file" id="mk_file_input" accept="image/*" style="display:none;" onchange="handleImageFileSelect(event)">
                
                <div id="fileUploadPrompt">
                    <i class="fa-solid fa-cloud-arrow-up" style="font-size:22px; color:#00c4c4; margin-bottom:4px;"></i>
                    <div style="font-size:13px; font-weight:700; color:#212529;">클릭하여 내 컴퓨터에서 사진 선택 (또는 여기로 파일 드래그)</div>
                    <div style="font-size:11.5px; color:#868e96; margin-top:2px;">파일을 첨부하면 위 URL 대신 첨부한 사진이 대표 썸네일로 적용됩니다.</div>
                </div>

                <!-- 파일이 선택되었을 때 표시되는 상태 바 -->
                <div id="fileAttachedInfo" style="display:none; align-items:center; justify-content:space-between; gap:10px; background:#fff; padding:8px 12px; border-radius:8px; border:1px solid #96f2d7;">
                    <div style="display:flex; align-items:center; gap:8px; font-size:13px; font-weight:700; color:#0ca678; overflow:hidden;">
                        <i class="fa-solid fa-circle-check"></i>
                        <span id="attachedFileName" style="white-space:nowrap; overflow:hidden; text-overflow:ellipsis;">image.jpg</span>
                    </div>
                    <button type="button" onclick="clearUploadedFile(event)" style="background:#fff5f5; color:#e03131; border:1px solid #ffc9c9; padding:4px 8px; border-radius:6px; font-size:11.5px; font-weight:800; cursor:pointer; flex-shrink:0;">
                        ✕ 파일 취소
                    </button>
                </div>
            </div>

            <label>핵심 스토리 요약 설명</label>
            <textarea name="coreMessage" id="mk_desc" placeholder="서포터들에게 보여줄 제품의 핵심 특장점을 입력하세요." oninput="updateMakerPreview()" required></textarea>

            <button type="submit" class="btn-submit" style="margin-top:18px;">심사 제출하기 (PENDING 상태로 등록)</button>
        </form>
    </div>

    <!-- ===================================================================
         오른쪽 컬럼: 실시간 미리보기 + 정산 시뮬레이터 + 내 프로젝트 현황 + 프로세스
         =================================================================== -->
    <div style="display:flex; flex-direction:column; gap:20px;">

        <!-- 1. 실시간 메인 스토어 노출 미리보기 & 정산 시뮬레이터 -->
        <div class="panel" style="margin-bottom:0;">
            <h3 style="margin-bottom:14px;">👀 실시간 스토어 카드 미리보기 & 예상 정산액</h3>
            
            <div style="display:grid; grid-template-columns: 230px 1fr; gap:18px; align-items:stretch;">
                <!-- 왼쪽: 실제 메인 페이지 카드 미리보기 -->
                <div class="card" style="box-shadow:0 4px 12px rgba(0,0,0,0.06);">
                    <div class="thumb-box">
                        <span class="badge-type" id="prev_type">펀딩+</span>
                        <img id="prev_img" src="https://cdn-funding-public.wadiz.io/studio/images/2026/10/12/c944a522-b96f-4e50-b4dc-ff0e2ef5a8df.jpeg" alt="미리보기" onerror="this.src='https://placehold.co/400x300/f1f3f5/adb5bd?text=Image+Preview';">
                    </div>
                    <div class="card-body" style="padding:12px;">
                        <div class="maker-name" id="prev_maker"><%= defaultMakerName %> · 생활가전</div>
                        <div class="card-title" id="prev_title" style="font-size:13.5px; margin-bottom:10px;">제목을 입력하면 여기에 실시간으로 표시됩니다</div>
                        <div class="card-stats">
                            <div class="progress-bar"><div class="progress-fill" style="width:100%;"></div></div>
                            <div class="stat-details" style="font-size:12px;">
                                <div><span class="rate">100%</span><span class="amount" id="prev_target_card">5,000,000원</span></div>
                                <span class="d-day" id="prev_days">30일 남음</span>
                            </div>
                        </div>
                    </div>
                </div>

                <!-- 오른쪽: 목표 금액 달성 시 예상 실수령액 계산기 -->
                <div style="background:#f8f9fa; border:1px solid #e9ecef; border-radius:12px; padding:16px; display:flex; flex-direction:column; justify-content:space-between;">
                    <div>
                        <div style="font-size:13px; font-weight:800; color:#212529; margin-bottom:10px;">
                            💰 목표 100% 달성 시 정산 시뮬레이션
                        </div>
                        <div style="display:flex; justify-content:space-between; font-size:13px; padding:6px 0; border-bottom:1px solid #e9ecef;">
                            <span style="color:#868e96;">목표 모집 금액</span>
                            <strong id="calc_target">5,000,000원</strong>
                        </div>
                        <div style="display:flex; justify-content:space-between; font-size:13px; padding:6px 0; border-bottom:1px solid #e9ecef;">
                            <span style="color:#868e96;">S-M-L 중개 수수료 (5%)</span>
                            <span id="calc_platform_fee" style="color:#e03131;">-250,000원</span>
                        </div>
                        <div style="display:flex; justify-content:space-between; font-size:13px; padding:6px 0; border-bottom:1px solid #e9ecef;">
                            <span style="color:#868e96;">PG 결제대행 수수료 (3%)</span>
                            <span id="calc_pg_fee" style="color:#e03131;">-150,000원</span>
                        </div>
                    </div>

                    <div style="background:#fff; border:1.5px solid #00c4c4; border-radius:10px; padding:12px; margin-top:10px;">
                        <div style="font-size:11.5px; color:#00c4c4; font-weight:800;">메이커 예상 실수령 정산액 (92%)</div>
                        <div id="calc_net_payout" style="font-size:20px; font-weight:900; color:#212529; margin-top:2px;">4,600,000원</div>
                    </div>
                </div>
            </div>
        </div>

        <!-- 2. 내가 등록한 프로젝트 심사 및 펀딩 현황 -->
        <div class="panel" style="margin-bottom:0;">
            <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:14px;">
                <h3 style="margin-bottom:0;">📊 내 프로젝트 심사 및 펀딩 현황 (<%= myProjects.size() %>건)</h3>
                <span style="font-size:12.5px; font-weight:800; color:#00c4c4;">
                    누적 모금액 <%= nf.format(myTotalFunded) %>원 (<%= myTotalSupporters %>명 참여)
                </span>
            </div>

            <% if (myProjects.isEmpty()) { %>
                <div style="background:#f8f9fa; border:1px dashed #ced4da; border-radius:12px; padding:28px 20px; text-align:center;">
                    <div style="font-size:32px; margin-bottom:8px;">🚀</div>
                    <div style="font-size:14.5px; font-weight:800; color:#212529; margin-bottom:4px;">
                        아직 개설 신청한 프로젝트가 없습니다.
                    </div>
                    <p style="font-size:13px; color:#868e96; line-height:1.5;">
                        왼쪽 양식을 작성하거나 <strong>[빠른 양식 자동완성]</strong> 버튼을 눌러<br>첫 번째 크라우드펀딩 프로젝트를 심사 제출해 보세요!
                    </p>
                </div>
            <% } else { 
                for (ProductDTO p : myProjects) { %>
                <div style="border: 1px solid #e9ecef; border-radius: 10px; padding: 14px; margin-bottom: 10px; display:flex; gap:14px; align-items:center; background:#fff;">
                    <img src="<%= p.getThumbnailUrl() %>" style="width:85px; height:65px; object-fit:cover; border-radius:6px;" onerror="this.src='https://placehold.co/150x120/f1f3f5/adb5bd?text=S-M-L';">
                    <div style="flex:1; min-width:0;">
                        <div style="display:flex; justify-content:space-between; margin-bottom:4px;">
                            <span class="status-badge <%= p.getStatus() %>"><%= p.getStatus() %></span>
                            <span style="font-size:12px; color:#868e96;">ID: #<%= p.getId() %> · <%= p.getRemainingDay() %>일 남음</span>
                        </div>
                        <a href="Detail.wa?id=<%= p.getId() %>" style="font-weight:700; font-size:14px; color:#212529; text-decoration:none; display:block; white-space:nowrap; overflow:hidden; text-overflow:ellipsis;">
                            <%= p.getTitle() %>
                        </a>
                        <div style="font-size:12.5px; color:#00c4c4; font-weight:800; margin-top:4px;">
                            누적 <%= nf.format(p.getTotalAmount()) %>원 (<%= p.getAchievementRate() %>%) · 서포터 <%= p.getSupporters() %>명
                        </div>
                    </div>
                </div>
            <%  }
               } %>
        </div>

        <!-- 3. 메이커 심사 및 오픈 프로세스 안내 -->
        <div class="panel" style="margin-bottom:0; background:#f8f9fa;">
            <h3 style="font-size:15px; margin-bottom:12px;">💡 S-M-L 프로젝트 오픈 및 심사 프로세스</h3>
            <div style="display:grid; grid-template-columns:repeat(4, 1fr); gap:10px; text-align:center; font-size:12px;">
                <div style="background:#fff; padding:12px 8px; border-radius:8px; border:1px solid #e9ecef;">
                    <div style="font-weight:900; color:#00c4c4; margin-bottom:4px;">STEP 1</div>
                    <strong style="display:block; color:#212529;">프로젝트 제출</strong>
                    <span style="color:#868e96; font-size:11px;">PENDING 대기 등록</span>
                </div>
                <div style="background:#fff; padding:12px 8px; border-radius:8px; border:1px solid #e9ecef;">
                    <div style="font-weight:900; color:#00c4c4; margin-bottom:4px;">STEP 2</div>
                    <strong style="display:block; color:#212529;">관리자 심사</strong>
                    <span style="color:#868e96; font-size:11px;">요건 및 펀딩+ 검수</span>
                </div>
                <div style="background:#fff; padding:12px 8px; border-radius:8px; border:1px solid #e9ecef;">
                    <div style="font-weight:900; color:#00c4c4; margin-bottom:4px;">STEP 3</div>
                    <strong style="display:block; color:#212529;">스토어 오픈</strong>
                    <span style="color:#868e96; font-size:11px;">APPROVED 즉시 노출</span>
                </div>
                <div style="background:#fff; padding:12px 8px; border-radius:8px; border:1px solid #e9ecef;">
                    <div style="font-weight:900; color:#00c4c4; margin-bottom:4px;">STEP 4</div>
                    <strong style="display:block; color:#212529;">모금 및 정산</strong>
                    <span style="color:#868e96; font-size:11px;">종료 후 7일 내 정산</span>
                </div>
            </div>
        </div>

    </div>
</div>

<%@ include file="wadiz_footer.jsp" %>

<script>
// 업로드된 이미지 데이터(Base64)를 보관하는 변수
let uploadedImageDataUrl = null;

// 드래그 앤 드롭 이벤트 지원
const dropZone = document.getElementById('fileDropZone');
dropZone.addEventListener('dragover', (e) => {
    e.preventDefault();
    dropZone.style.background = '#e6fcf5';
});
dropZone.addEventListener('dragleave', (e) => {
    e.preventDefault();
    dropZone.style.background = '#f8fffe';
});
dropZone.addEventListener('drop', (e) => {
    e.preventDefault();
    dropZone.style.background = '#f8fffe';
    if (e.dataTransfer.files && e.dataTransfer.files[0]) {
        processImageFile(e.dataTransfer.files[0]);
    }
});

// 파일 선택 시 실행
function handleImageFileSelect(event) {
    const file = event.target.files[0];
    if (file) {
        processImageFile(file);
    }
}

// HTML5 Canvas를 이용해 이미지를 깔끔하게 리사이징(최대 폭 800px) 후 데이터 URL로 변환
function processImageFile(file) {
    if (!file.type.startsWith('image/')) {
        alert('이미지 파일(JPG, PNG, WEBP 등)만 업로드할 수 있습니다.');
        return;
    }

    const reader = new FileReader();
    reader.onload = function(e) {
        const img = new Image();
        img.onload = function() {
            const canvas = document.createElement('canvas');
            const maxWidth = 800;
            let width = img.width;
            let height = img.height;

            if (width > maxWidth) {
                height = Math.round((height * maxWidth) / width);
                width = maxWidth;
            }

            canvas.width = width;
            canvas.height = height;
            const ctx = canvas.getContext('2d');
            ctx.drawImage(img, 0, 0, width, height);

            // 용량 최적화된 JPEG Data URL 생성
            uploadedImageDataUrl = canvas.toDataURL('image/jpeg', 0.85);

            // UI 업데이트: 첨부 완료 표시 & URL 입력창 비활성화 안내
            document.getElementById('fileUploadPrompt').style.display = 'none';
            document.getElementById('fileAttachedInfo').style.display = 'flex';
            document.getElementById('attachedFileName').textContent = file.name + ' (첨부 완료)';
            
            const urlInput = document.getElementById('mk_thumb_url');
            urlInput.style.background = '#f1f3f5';
            urlInput.style.color = '#adb5bd';

            updateMakerPreview();
        };
        img.src = e.target.result;
    };
    reader.readAsDataURL(file);
}

// 첨부된 파일 취소 후 다시 URL 모드로 복귀
function clearUploadedFile(event) {
    if (event) event.stopPropagation();
    uploadedImageDataUrl = null;
    document.getElementById('mk_file_input').value = '';
    document.getElementById('fileUploadPrompt').style.display = 'block';
    document.getElementById('fileAttachedInfo').style.display = 'none';

    const urlInput = document.getElementById('mk_thumb_url');
    urlInput.style.background = '#fff';
    urlInput.style.color = '#212529';

    updateMakerPreview();
}

// URL 입력창을 직접 수정하면 파일 첨부 해제 후 URL 우선 적용
function onUrlInput() {
    if (uploadedImageDataUrl !== null) {
        clearUploadedFile(null);
    }
    updateMakerPreview();
}

// 폼 제출 직전 최종 썸네일 값 확인
function prepareMakerSubmit() {
    const finalInput = document.getElementById('final_thumb_data');
    const urlVal = document.getElementById('mk_thumb_url').value.trim();

    if (uploadedImageDataUrl) {
        finalInput.value = uploadedImageDataUrl;
    } else if (urlVal) {
        finalInput.value = urlVal;
    } else {
        alert('대표 썸네일 이미지 URL을 입력하거나 사진 파일을 업로드해 주세요.');
        return false;
    }
    return true;
}

// 실시간 미리보기 & 정산액 계산 업데이트
function updateMakerPreview() {
    const title = document.getElementById('mk_title').value.trim() || '제목을 입력하면 여기에 실시간으로 표시됩니다';
    const category = document.getElementById('mk_category').value;
    const type = document.getElementById('mk_type').value;
    const maker = document.getElementById('mk_maker').value.trim() || '공식메이커';
    const days = document.getElementById('mk_days').value || '30';
    const target = parseInt(document.getElementById('mk_target').value) || 0;
    const urlThumb = document.getElementById('mk_thumb_url').value.trim();

    const activeThumb = uploadedImageDataUrl ? uploadedImageDataUrl : urlThumb;

    document.getElementById('prev_title').textContent = title;
    document.getElementById('prev_maker').textContent = maker + ' · ' + category;
    document.getElementById('prev_type').textContent = (type === 'PREORDER') ? '프리오더' : '펀딩+';
    document.getElementById('prev_days').textContent = days + '일 남음';
    document.getElementById('prev_target_card').textContent = target.toLocaleString() + '원';
    
    if (activeThumb) {
        document.getElementById('prev_img').src = activeThumb;
        document.getElementById('final_thumb_data').value = activeThumb;
    }

    const platformFee = Math.round(target * 0.05);
    const pgFee = Math.round(target * 0.03);
    const netPayout = Math.max(0, target - platformFee - pgFee);

    document.getElementById('calc_target').textContent = target.toLocaleString() + '원';
    document.getElementById('calc_platform_fee').textContent = '-' + platformFee.toLocaleString() + '원';
    document.getElementById('calc_pg_fee').textContent = '-' + pgFee.toLocaleString() + '원';
    document.getElementById('calc_net_payout').textContent = netPayout.toLocaleString() + '원';
}

function applyPreset(presetType) {
    clearUploadedFile(null);
    if (presetType === 'tech') {
        document.getElementById('mk_title').value = '[S-M-L 단독] 1초 만에 얼음물 완성! 초소형 스마트 데스크 텀블러';
        document.getElementById('mk_category').value = '생활가전';
        document.getElementById('mk_type').value = 'REWARD';
        document.getElementById('mk_days').value = 25;
        document.getElementById('mk_target').value = 10000000;
        if (document.getElementById('mk_price')) document.getElementById('mk_price').value = 49000;
        document.getElementById('mk_thumb_url').value = 'https://images.unsplash.com/photo-1546868871-7041f2a55e12?auto=format&fit=crop&w=800&q=80';
        document.getElementById('mk_desc').value = '책상 위에서 24시간 차가운 온도를 유지해주는 펠티어 반도체 냉각 스마트 텀블러입니다.';
    } else if (presetType === 'beauty') {
        document.getElementById('mk_title').value = '[누적 3억 앵콜] 모공 밀도 200% 케어, 순수 비타민C 고농축 앰플';
        document.getElementById('mk_category').value = '스킨케어';
        document.getElementById('mk_type').value = 'PREORDER';
        document.getElementById('mk_days').value = 14;
        document.getElementById('mk_target').value = 5000000;
        if (document.getElementById('mk_price')) document.getElementById('mk_price').value = 29000;
        document.getElementById('mk_thumb_url').value = 'https://images.unsplash.com/photo-1620916566398-39f1143ab7be?auto=format&fit=crop&w=800&q=80';
        document.getElementById('mk_desc').value = '자극 없이 피부 깊숙이 흡수되는 리포좀 공법의 프리미엄 데일리 비타민 앰플입니다.';
    } else if (presetType === 'food') {
        document.getElementById('mk_title').value = '설탕 0g인데 꾸덕함 그대로! 벨기에산 다크초코 프로틴 그릭요거트';
        document.getElementById('mk_category').value = '디저트·간식';
        document.getElementById('mk_type').value = 'REWARD';
        document.getElementById('mk_days').value = 20;
        document.getElementById('mk_target').value = 3000000;
        if (document.getElementById('mk_price')) document.getElementById('mk_price').value = 18000;
        document.getElementById('mk_thumb_url').value = 'https://images.unsplash.com/photo-1488477181946-6428a0291777?auto=format&fit=crop&w=800&q=80';
        document.getElementById('mk_desc').value = '당류 걱정 없이 맛있기는 고단백 수제 그릭요거트 & 그래놀라 패키지입니다.';
    }
    updateMakerPreview();
}
</script>
</body>
</html>