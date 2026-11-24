<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.text.NumberFormat, wadiz.product.dto.ProductDTO, wadiz.product.dao.ProductDAO" %>     
<%
    request.setCharacterEncoding("UTF-8");

	//[신규] 마이페이지에서 '기본 배송지 전용 저장(mode=saveShippingAddr)'을 눌렀을 때 즉시 세션 반영
	if ("saveShippingAddr".equals(request.getParameter("mode"))) {
	    String defName = request.getParameter("def_name") != null ? request.getParameter("def_name").trim() : "";
	    String defPhone = request.getParameter("def_phone") != null ? request.getParameter("def_phone").trim() : "";
	    String defAddr1 = request.getParameter("def_addr1") != null ? request.getParameter("def_addr1").trim() : "";
	    String defAddr2 = request.getParameter("def_addr2") != null ? request.getParameter("def_addr2").trim() : "";
	    String defReq = request.getParameter("def_req") != null ? request.getParameter("def_req").trim() : "문 앞에 놓아주세요";
	
	    session.setAttribute("sml_def_name", defName);
	    session.setAttribute("sml_def_phone", defPhone);
	    session.setAttribute("sml_def_addr1", defAddr1);
	    session.setAttribute("sml_def_addr2", defAddr2);
	    session.setAttribute("sml_def_req", defReq);
	
	    response.sendRedirect("MyPage.wa?tab=shipping&addrSaved=1");
	    return;
	}

    List<String[]> orders = (List<String[]>) request.getAttribute("orders");
    if (orders == null) {
        response.sendRedirect("MyPage.wa");
        return;
    }

    List<ProductDTO> myProjects = (List<ProductDTO>) request.getAttribute("myProjects");
    Map<Integer, String[]> projectMetaMap = (Map<Integer, String[]>) request.getAttribute("projectMetaMap");
    if (projectMetaMap == null) projectMetaMap = new HashMap<Integer, String[]>();
    
    if (myProjects == null) myProjects = new ArrayList<ProductDTO>();

    Map<String, String> userDetail = (Map<String, String>) request.getAttribute("userDetail");
    String userName = (String) request.getAttribute("userName");
    String userId = (String) request.getAttribute("userId");
    
    boolean profileVerified = Boolean.TRUE.equals(request.getAttribute("profileVerified"));
    boolean isSocialUser = Boolean.TRUE.equals(request.getAttribute("isSocialUser"));
    String socialProvider = request.getAttribute("socialProvider") != null ? (String) request.getAttribute("socialProvider") : "";

    String userEmail = (userDetail != null && userDetail.get("email") != null) ? userDetail.get("email") : "";
    String userPhone = (userDetail != null && userDetail.get("phone") != null) ? userDetail.get("phone") : "";
    String userAddr = (userDetail != null && userDetail.get("address") != null) ? userDetail.get("address") : "";

    // 세션에 저장된 상세 기본 배송지 확인 (없으면 DB 회원정보로 자동 세팅)
    String savedDefName = (String) session.getAttribute("sml_def_name");
    if (savedDefName == null || savedDefName.isEmpty()) savedDefName = (userName != null ? userName : "");

    String savedDefPhone = (String) session.getAttribute("sml_def_phone");
    if (savedDefPhone == null || savedDefPhone.isEmpty()) savedDefPhone = userPhone;

    String savedDefAddr1 = (String) session.getAttribute("sml_def_addr1");
    if (savedDefAddr1 == null || savedDefAddr1.isEmpty()) savedDefAddr1 = userAddr;

    String savedDefAddr2 = (String) session.getAttribute("sml_def_addr2");
    if (savedDefAddr2 == null) savedDefAddr2 = "";

    String savedDefReq = (String) session.getAttribute("sml_def_req");
    if (savedDefReq == null || savedDefReq.isEmpty()) savedDefReq = "문 앞에 놓아주세요";

    String initialTab = request.getParameter("tab") != null ? request.getParameter("tab") : "orders";
    String updated = request.getParameter("updated");
    String canceled = request.getParameter("canceled");
    String addrSaved = request.getParameter("addrSaved");
    String projMsg = request.getParameter("projMsg");

    NumberFormat nf = NumberFormat.getInstance();
    long totalSpent = 0;
    for (String[] o : orders) {
        String st = o.length > 10 ? o[10] : "SUCCESS";
        if ("SUCCESS".equalsIgnoreCase(st)) {
            totalSpent += Long.parseLong(o[3]);
        }
    }

    // 누적 결제액 기반 서포터 멤버십 등급 산출
    String memberGrade = "🌱 프렌즈 서포터";
    String gradeColor = "#0ca678";
    if (totalSpent >= 300000) {
        memberGrade = "💎 VIP 서포터";
        gradeColor = "#7950f2";
    } else if (totalSpent >= 100000) {
        memberGrade = "🥇 골드 서포터";
        gradeColor = "#f59f00";
    } else if (totalSpent >= 30000) {
        memberGrade = "🥈 실버 서포터";
        gradeColor = "#1971c2";
    }
%>
<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
   	<meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>마이페이지 - S-M-L</title>
    <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css" />
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <link rel="stylesheet" href="wadiz_style.css?v=19">
    <script src="//t1.daumcdn.net/mapjsapi/bundle/postcode/prod/postcode.v2.js"></script>
</head>
<body>
<header>
    <div class="inner" style="max-width:1060px;">
        <a href="Main.wa" class="logo">S-M-L 마이페이지</a>
        <div style="display:flex; gap:16px; align-items:center;">
            <%@ include file="wadiz_notify.jsp" %>
            <a href="Support.wa" class="btn-header">고객센터 🎧</a>
            <a href="Wish.wa" class="btn-header">찜 목록 💖</a>
            <a href="Cart.wa" class="btn-header">장바구니 🛒</a>
            <a href="Maker.wa" class="btn-header">메이커 스튜디오 🛠️</a>
            <a href="Logout.wa" style="text-decoration:none; font-weight:700; color:#e03131; font-size:14px;">로그아웃</a>
            <a href="Main.wa" style="text-decoration:none; font-weight:700; color:#495057; font-size:14px;">← 메인으로</a>
        </div>
    </div>
</header>

<div class="container" style="max-width:1060px;">
    <% if ("1".equals(updated)) { %>
        <div class="alert-toast">✅ 회원 개인정보 및 기본 배송지가 성공적으로 수정되었습니다!</div>
    <% } %>
    <% if ("1".equals(addrSaved)) { %>
        <div class="alert-toast">🚚 기본 배송지가 저장되었습니다! 이제 결제창에서 [기본 배송지와 동일] 체크 시 자동 입력됩니다.</div>
    <% } %>
    <% if ("1".equals(canceled)) { %>
        <div class="alert-toast">🔄 선택한 펀딩 참여 내역이 정상적으로 취소(환불) 처리되었으며 프로젝트 모금액에서 차감되었습니다.</div>
    <% } %>
    <% if ("cancel".equals(projMsg)) { %>
        <div class="alert-toast">🚫 프로젝트 취소 신청이 정상적으로 접수되었습니다.</div>  
    <% } else if ("edit".equals(projMsg)) { %>
        <div class="alert-toast">✏️ 프로젝트 수정 신청이 정상적으로 접수되었습니다.</div>
    <% } else if ("expired".equals(projMsg)) { %>
        <div class="alert-toast" style="background:#fff5f5; color:#e03131; border-color:#ffc9c9;">⚠️ 진행 기간이 종료된 프로젝트는 수정/취소 신청을 할 수 없습니다.</div>
    <% } %>
    <% if ("cancel".equals(projMsg)) { %>
        <div class="alert-toast">🚫 프로젝트 취소 신청이 접수되었습니다. 관리자 승인 후 취소 처리됩니다.</div>
    <% } else if ("edit".equals(projMsg)) { %>
        <div class="alert-toast">✏️ 프로젝트 수정 권한 신청이 접수되었습니다. 관리자가 승인하면 즉시 수정 버튼이 열립니다.</div>
    <% } else if ("editDone".equals(projMsg)) { %>
        <div class="alert-toast">✅ 프로젝트 내용·금액·종료일이 성공적으로 수정되었으며 변경 기록이 DB에 저장되었습니다!</div>
    <% } else if ("editDenied".equals(projMsg)) { %>
        <div class="alert-toast" style="background:#fff5f5; color:#e03131; border-color:#ffc9c9;">⚠️ 관리자 수정 권한 승인을 받은 프로젝트만 수정할 수 있습니다.</div>
    <% } else if ("expired".equals(projMsg)) { %>
        <div class="alert-toast" style="background:#fff5f5; color:#e03131; border-color:#ffc9c9;">⚠️ 진행 기간이 종료되었거나 취소된 프로젝트는 신청할 수 없습니다.</div>
    <% } %>

    <!-- 상단 프로필 요약 배너 -->
    <div class="mypage-profile-banner" style="display:flex; justify-content:space-between; align-items:center; gap:24px; flex-wrap:wrap;">
        
        <!-- 좌측: 유저 프로필 및 기본 배송지 요약 -->
        <div class="profile-user-box" style="flex:1; min-width:320px; display:flex; align-items:center; gap:18px;">
            <div class="profile-avatar-lg" style="flex-shrink:0;">
                <%= userName != null && !userName.isEmpty() ? userName.substring(0, 1) : "S" %>
            </div>
            <div style="min-width:0; flex:1;">
                <div style="display:flex; align-items:center; gap:8px; flex-wrap:wrap;">
                    <span style="font-size:12.5px; color:#00c4c4; font-weight:800;">S-M-L 공식 서포터 · 메이커</span>
                    <span style="background:<%= gradeColor %>; color:#fff; font-size:11px; font-weight:900; padding:2px 8px; border-radius:20px; white-space:nowrap;">
                        <%= memberGrade %>
                    </span>
                </div>
                <h2 style="font-size:22px; font-weight:900; margin:4px 0 3px; color:#212529;">
                    <%= userName %>님 (<%= userId %>)
                </h2>
                <div style="font-size:13px; color:#868e96;">
                    <%= userEmail.isEmpty() ? "이메일 미등록" : userEmail %> · <%= savedDefPhone.isEmpty() ? "연락처 미등록" : savedDefPhone %>
                </div>

                <!-- 기본 배송지 안내 -->
                <div style="margin-top:8px; display:flex; align-items:center; gap:10px; flex-wrap:wrap;">
                    <% if (!savedDefAddr1.isEmpty()) { %>
                        <span style="font-size:12.5px; color:#495057; font-weight:700; background:#f8f9fa; padding:4px 10px; border-radius:6px; border:1px solid #e9ecef;">
                            📍 기본배송지: <%= savedDefAddr1 %> <%= savedDefAddr2 %>
                        </span>
                    <% } %>
                </div>
            </div>
        </div>

        <!-- 우측: 4대 활동 통계 박스 (글자 세로 꺾임 원천 차단) -->
        <div class="profile-stats-row" style="flex-shrink:0; display:flex; align-items:center;">
            <div class="profile-stat-box" onclick="switchMyTab('orders')" style="cursor:pointer; white-space:nowrap; min-width:95px; padding:0 16px;">
                <span class="num" style="white-space:nowrap;"><%= orders.size() %>건</span>
                <span class="txt" style="white-space:nowrap;">주문·펀딩 내역</span>
            </div>
            <div class="profile-stat-box" onclick="switchMyTab('orders')" style="cursor:pointer; white-space:nowrap; min-width:115px; padding:0 16px;">
                <span class="num" style="white-space:nowrap;"><%= nf.format(totalSpent) %>원</span>
                <span class="txt" style="white-space:nowrap;">누적 유효 결제액</span>
            </div>
            <div class="profile-stat-box" onclick="switchMyTab('projects')" style="cursor:pointer; white-space:nowrap; min-width:95px; padding:0 16px;">
                <span class="num" style="white-space:nowrap;"><%= myProjects.size() %>건</span>
                <span class="txt" style="white-space:nowrap;">내가 만든 프로젝트</span>
            </div>
            <div class="profile-stat-box" onclick="switchMyTab('history')" style="cursor:pointer; white-space:nowrap; min-width:95px; padding:0 16px;">
                <span class="num" id="watchCountStat" style="white-space:nowrap;">0건</span>
                <span class="txt" style="white-space:nowrap;">나의 시청 기록</span>
            </div>
        </div>

    </div>

    <!-- 5대 기능 탭 네비게이션 (기본 배송지 & 쿠폰함 탭 추가!) -->
    <div class="mypage-tabs">
        <button type="button" class="mypage-tab-btn" id="btn-orders" onclick="switchMyTab('orders')">
            📦 주문 · 펀딩 참여 내역 (<%= orders.size() %>)
        </button>
        <button type="button" class="mypage-tab-btn" id="btn-shipping" onclick="switchMyTab('shipping')">
            📍 기본 배송지 관리
        </button>
        <button type="button" class="mypage-tab-btn" id="btn-projects" onclick="switchMyTab('projects')">
            🛠️ 내가 만든 프로젝트 (<%= myProjects.size() %>)
        </button>
        <button type="button" class="mypage-tab-btn" id="btn-history" onclick="switchMyTab('history')">
            🕒 나의 시청 기록
        </button>
        <button type="button" class="mypage-tab-btn" id="btn-profile" onclick="switchMyTab('profile')">
            ⚙️ 개인정보 · 비밀번호 수정
        </button>
    </div>

    <!-- ===================================================================
         탭 1: 주문 · 펀딩 참여 내역
         =================================================================== -->
    <div class="mypage-tab-content" id="tab-orders">
        <% if (orders.isEmpty()) { %>
            <div class="panel" style="padding:50px; text-align:center; color:#868e96;">
                아직 참여한 주문·펀딩 내역이 없습니다. 상세 페이지에서 마음에 드는 리워드를 펀딩해 보세요!<br><br>
                <a href="Main.wa" style="color:#00c4c4; font-weight:800;">인기 프로젝트 둘러보기 →</a>
            </div>
        <% } else { 
            for (String[] o : orders) { 
                long amt = Long.parseLong(o[3]);
                int qty = o.length > 8 ? Integer.parseInt(o[8]) : 1;
                String payMethod = o.length > 9 ? o[9] : "CARD";
                boolean reservedV2=o.length>13 && Boolean.parseBoolean(o[13]);
                String payStatus = o.length > 10 ? o[10] : "SUCCESS";
                String rName = (o.length > 11 && !o[11].isEmpty()) ? o[11] : userName;
                String addr = (o.length > 12 && !o[12].isEmpty()) ? o[12] : userAddr;
                boolean isFail = "FAIL".equalsIgnoreCase(payStatus);
                boolean isCanceled = "CANCELED".equalsIgnoreCase(payStatus);
        %>
            <div class="order-card" style="<%= isCanceled ? "opacity:0.65; background:#f8f9fa;" : "" %>">
                <a href="Detail.wa?id=<%= o[1] %>">
                    <img src="<%= o[7] %>" alt="썸네일" onerror="this.src='https://placehold.co/200x150/f1f3f5/adb5bd?text=S-M-L';">
                </a>
                <div style="flex:1;">
                    <div style="display:flex; align-items:center; gap:8px; margin-bottom:4px;">
                        <% if(reservedV2){ %><span class="badge badge-mint"<% if ("REFUNDED".equals(payStatus)) { %> style="background:#fa5252; color:#fff;"<% } %>><%=wadiz.order.payment.FundingWeb.status(payStatus)%></span><% } else if (isCanceled) { %>
                            <span class="badge" style="background:#e9ecef; color:#495057;">펀딩 취소됨 (환불완료)</span>
                        <% } else if (isFail) { %>
                            <span class="badge REJECTED">결제 재확인 필요</span>
                        <% } else { %>
                            <span class="badge badge-mint">결제 완료 (<%= payMethod %>)</span>
                        <% } %>
                        <span style="font-size:12.5px; color:#868e96;">주문번호 #<%= o[0] %> · <%= o[4] %></span>
                    </div>
                    <h4 style="font-size:16px; margin: 4px 0;">
                        <a href="Detail.wa?id=<%= o[1] %>" style="color:#212529; text-decoration:none;"><%= o[5] %></a>
                    </h4>
                    <div style="font-size:13.5px; color:#495057;">
                        선택 리워드: <strong><%= o[2] %></strong> (수량 <%= qty %>개)
                    </div>
                    <div style="font-size:12.5px; color:#868e96; margin-top:4px;">
                        🚚 배송지: <%= rName %> · <%= addr %>
                    </div>
                </div>
                <div style="text-align:right; display:flex; flex-direction:column; align-items:flex-end; gap:8px;">
                    <div style="font-size:19px; font-weight:900; <%= isCanceled ? "color:#adb5bd; text-decoration:line-through;" : "color:#00c4c4;" %>">
                        <%= nf.format(amt) %>원
                    </div>
                    <div style="display:flex; gap:6px;">
                        <a href="OrderDetail.wa?order_id=<%= o[0] %>" style="padding:7px 12px; border:1px solid #ced4da; border-radius:6px; font-size:12.5px; font-weight:700; color:#495057; background:#fff;">
                            상세 보기 · 영수증
                        </a>
                    </div>
                </div>
            </div>
        <%  }
           } %>
    </div>

    <!-- ===================================================================
         [신규 탭] 📍 기본 배송지 설정 (주문서 체크박스 100% 연동) & 쿠폰함
         =================================================================== -->
    <div class="mypage-tab-content" id="tab-shipping">
       	<div style="max-width:650px; margin:0 auto;">

            <!-- 왼쪽: 기본 배송지 등록 및 수정 카드 -->
            <div class="panel" style="border:1.5px solid #00c4c4; margin-bottom:0;">
                <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:10px;">
                    <h3 style="margin:0; border:none; padding:0;">📍 내 기본 배송지 설정</h3>
                    <span style="background:#e6fcf5; color:#0ca678; font-size:11.5px; font-weight:800; padding:3px 9px; border-radius:20px;">
                        결제창 [기본 배송지와 동일] 자동 연동
                    </span>
                </div>
                <p style="font-size:13px; color:#868e96; margin-bottom:18px;">
                    이곳에 기본 배송지를 저장해 두시면 리워드 결제 주문서에서 <strong>[☑️ 내 회원정보(기본 배송지)와 동일]</strong> 체크 시 아래 정보가 즉시 입력됩니다.
                </p>

                <form action="wadiz_mypage.jsp" method="post" onsubmit="syncDefaultShippingToLocal()">
                    <input type="hidden" name="mode" value="saveShippingAddr">

                    <div style="display:grid; grid-template-columns:1fr 1fr; gap:12px;">
                        <div>
                            <label>수령인 이름 *</label>
                            <input type="text" name="def_name" id="def_name" value="<%= savedDefName %>" placeholder="수령인 성함 입력" required>
                        </div>
                        <div>
                            <label>수령인 연락처 *</label>
                            <input type="hidden" name="def_phone" id="def_phone" value="<%= savedDefPhone %>">
                            <div style="display:flex; align-items:center; gap:5px;">
                                <input type="text" value="010" readonly style="width:60px; text-align:center; background:#f1f3f5; color:#495057; font-weight:700; margin:0; padding:10px 4px;">
                                <span style="font-weight:800; color:#868e96;">-</span>
                                <input type="text" id="def_phone_mid" inputmode="numeric" maxlength="4" placeholder="0000"
                                       oninput="onlyNum4(this, 'def_phone_last')" style="flex:1; min-width:0; text-align:center; margin:0; padding:10px 4px;" required>
                                <span style="font-weight:800; color:#868e96;">-</span>
                                <input type="text" id="def_phone_last" inputmode="numeric" maxlength="4" placeholder="0000"
                                       oninput="onlyNum4(this, null)" style="flex:1; min-width:0; text-align:center; margin:0; padding:10px 4px;" required>
                            </div>
                        </div>
                    </div>

                    <label>기본 배송지 주소 (우편번호 검색) *</label>
                    <div class="addr-row" style="display:flex; gap:8px; margin-bottom:8px;">
                        <input type="text" name="def_addr1" id="def_addr1" value="<%= savedDefAddr1 %>" placeholder="우편번호 검색을 클릭하세요" required readonly onclick="findDefaultShippingAddr()" style="flex:1; background:#f8f9fa; cursor:pointer; margin:0;">
                        <button type="button" class="btn-addr" onclick="findDefaultShippingAddr()" style="padding:0 16px; background:#212529; color:#fff; border:none; border-radius:8px; font-weight:800; font-size:13px; cursor:pointer; white-space:nowrap;">
                            우편번호 검색
                        </button>
                    </div>

                    <input type="text" name="def_addr2" id="def_addr2" value="<%= savedDefAddr2 %>" placeholder="상세 주소 입력 (예: 101동 1202호, 없을 경우 비워두셔도 됩니다)">

                    <label>📦 기본 배송 시 요청사항</label>
                    <select name="def_req" id="def_req">
                        <option value="문 앞에 놓아주세요" <%= "문 앞에 놓아주세요".equals(savedDefReq) ? "selected" : "" %>>문 앞에 놓아주세요</option>
                        <option value="경비실에 맡겨주세요" <%= "경비실에 맡겨주세요".equals(savedDefReq) ? "selected" : "" %>>경비실에 맡겨주세요</option>
                        <option value="배송 전 미리 연락 바랍니다" <%= "배송 전 미리 연락 바랍니다".equals(savedDefReq) ? "selected" : "" %>>배송 전 미리 연락 바랍니다</option>
                        <option value="택배함에 넣어주세요" <%= "택배함에 넣어주세요".equals(savedDefReq) ? "selected" : "" %>>택배함에 넣어주세요</option>
                    </select>

                    <button type="submit" class="btn-pay" style="margin-top:16px;">
                        💾 이 주소를 내 기본 배송지로 저장하기
                    </button>
                </form>
            </div>
        </div>
    </div>

    <!-- ===================================================================
         탭 2: 내가 만든 프로젝트 내역
         =================================================================== -->
    <!-- ===================================================================
         탭 2: 내가 만든 프로젝트 내역 (수정 권한 UI · 회색 반투명 취소 기록 보존)
         =================================================================== -->
    <div class="mypage-tab-content" id="tab-projects">
        <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:16px;">
            <p style="font-size:14px; color:#495057;">내가 직접 개설 신청한 프로젝트의 심사 상태, 수정 권한, 취소 기록 및 실시간 모금 현황입니다.</p>
            <a href="Maker.wa" style="padding:9px 16px; background:#00c4c4; color:#fff; border-radius:8px; font-size:13px; font-weight:800;">
                + 새 프로젝트 만들기
            </a>
        </div>

        <% if (myProjects.isEmpty()) { %>
            <div class="panel" style="padding:50px; text-align:center; color:#868e96;">
                아직 개설한 프로젝트가 없습니다. 메이커 스튜디오에서 나만의 아이디어를 런칭해 보세요!<br><br>
                <a href="Maker.wa" style="color:#00c4c4; font-weight:800;">메이커 스튜디오 바로가기 →</a>
            </div>
        <% } else { 
            for (ProductDTO mp : myProjects) { 
                String st = mp.getStatus() != null ? mp.getStatus() : "APPROVED";
                boolean isCanceled = "CANCELED".equalsIgnoreCase(st);
                boolean isEditAllowed = "EDIT_ALLOWED".equalsIgnoreCase(st);
                boolean isEditReq = "EDIT_REQ".equalsIgnoreCase(st);
                boolean isCancelReq = "CANCEL_REQ".equalsIgnoreCase(st);
                boolean isExpired = mp.getRemainingDay() <= 0 && !isEditAllowed;

                String[] meta = projectMetaMap.get(mp.getId());
                String endDateStr = (meta != null && meta[0] != null) ? meta[0] : java.time.LocalDate.now().plusDays(Math.max(0, mp.getRemainingDay())).toString();
                String updDateStr = (meta != null && meta[2] != null && !"-".equals(meta[2])) ? meta[2] : "";

                String stLabel = "APPROVED".equalsIgnoreCase(st) ? "✅ 승인완료"
                               : ("REJECTED".equalsIgnoreCase(st) ? "❌ 심사반려"
                               : (isCanceled ? "🚫 취소 완료 (기록 보존)"
                               : (isEditAllowed ? "🔓 수정 권한 승인됨"
                               : (isCancelReq ? "⏳ 취소 승인 대기중"
                               : (isEditReq ? "⏳ 수정 승인 대기중" : "⏳ 심사대기")))));

                String cardStyle = isCanceled
                    ? "opacity:0.55; background:#f1f3f5; filter:grayscale(75%); border:1.5px dashed #adb5bd;"
                    : (isEditAllowed ? "border:2px solid #00c4c4; background:#f3fdfc;" : "");

                String safeTitle = mp.getTitle() != null ? mp.getTitle().replace("\\", "\\\\").replace("'", "\\'").replace("\"", "&quot;") : "";
                String safeCore = mp.getCoreMessage() != null ? mp.getCoreMessage().replace("\\", "\\\\").replace("'", "\\'").replace("\"", "&quot;").replace("\r", " ").replace("\n", " ") : "";
        %>
            <div class="order-card" style="<%= cardStyle %>">
                <a href="<%= isCanceled ? "javascript:void(0)" : ("Detail.wa?id=" + mp.getId()) %>" style="<%= isCanceled ? "pointer-events:none;" : "" %>">
                    <img src="<%= mp.getThumbnailUrl() %>" alt="썸네일" onerror="this.src='https://placehold.co/200x150/f1f3f5/adb5bd?text=S-M-L';">
                </a>
                <div style="flex:1;">
                    <div style="display:flex; align-items:center; gap:8px; margin-bottom:4px; flex-wrap:wrap;">
                        <span class="status-badge <%= st %>"
                              style="<%= isCanceled ? "background:#495057; color:#fff;" : (isEditAllowed ? "background:#00c4c4; color:#fff;" : "") %>">
                            <%= stLabel %>
                        </span>
                        <span style="font-size:12px; color:#868e96;">
                            프로젝트 #<%= mp.getId() %> · <%= mp.getCategory() %> · 
                            <% if (isCanceled) { %>
                                <strong style="color:#495057;">취소 처리됨</strong>
                            <% } else if (mp.getRemainingDay() <= 0) { %>
                                <strong style="color:#e03131;">기간 만료 (<%= endDateStr %>)</strong>
                            <% } else { %>
                                종료일 <strong><%= endDateStr %></strong> (D-<%= mp.getRemainingDay() %>일)
                            <% } %>
                        </span>
                    </div>
                    <h4 style="font-size:16px; margin:4px 0; <%= isCanceled ? "text-decoration:line-through; color:#868e96;" : "" %>">
                        <a href="<%= isCanceled ? "javascript:void(0)" : ("Detail.wa?id=" + mp.getId()) %>"
                           style="<%= isCanceled ? "color:#868e96; pointer-events:none;" : "" %>"><%= mp.getTitle() %></a>
                    </h4>
                    <div style="font-size:13px; color:#868e96;">
                        목표 금액: <strong><%= nf.format(mp.getTargetAmount()) %>원</strong>
                        <% if (!updDateStr.isEmpty()) { %>
                            <span style="margin-left:8px; font-size:11.5px; color:#0ca678;">· 최근 반영: <%= updDateStr %></span>
                        <% } %>
                    </div>
                    <% if (isCanceled) { %>
                        <div style="margin-top:6px; font-size:12px; color:#495057; font-weight:700;">
                            📌 관리자 승인으로 취소된 프로젝트입니다. (기존 기록 보존)
                        </div>
                    <% } else if (isEditAllowed) { %>
                        <div style="margin-top:6px; font-size:12px; color:#087f5b; font-weight:800;">
                            ✨ 관리자가 수정 권한을 승인했습니다! 우측 버튼으로 제목·금액·종료일을 직접 수정하세요.
                        </div>
                    <% } %>
                </div>
                <div style="text-align:right; display:flex; flex-direction:column; align-items:flex-end; gap:8px;">
                    <div>
                        <div style="font-size:18px; font-weight:900; <%= isCanceled ? "color:#868e96; text-decoration:line-through;" : "color:#00c4c4;" %>">
                            <%= nf.format(mp.getTotalAmount()) %>원
                        </div>
                        <div style="font-size:12.5px; font-weight:800; color:#495057;">
                            달성률 <%= nf.format(mp.getAchievementRate()) %>% (서포터 <%= mp.getSupporters() %>명)
                        </div>
                    </div>
                    <div style="display:flex; gap:6px; flex-wrap:wrap; justify-content:flex-end;">
					    <% if (isCanceled) { %>
					        <button type="button" disabled style="padding:7px 12px; border:1px solid #ced4da; border-radius:6px; font-size:12px; font-weight:800; color:#6c757d; background:#e9ecef; cursor:not-allowed;">
					            🚫 취소 완료됨
					        </button>
					    <% } else { %>
					        <a href="MakerManage.wa?id=<%= mp.getId() %>"
					           style="padding:8px 14px; border:none; border-radius:6px; font-size:12.5px; font-weight:800; color:#fff; background:#212529; text-decoration:none;">
					            📊 판매자 관리
					        </a>
					
					        <% if (isEditAllowed) { %>
					            <button type="button"
					                    onclick="openApplyEditModal(<%= mp.getId() %>, '<%= safeTitle %>', '<%= safeCore %>', <%= mp.getTargetAmount() %>, <%= mp.getTotalAmount() %>, '<%= endDateStr %>', <%= mp.getRemainingDay() %>)"
					                    style="padding:8px 14px; border:none; border-radius:6px; font-size:12.5px; font-weight:900; color:#fff; background:#00c4c4; cursor:pointer; box-shadow:0 2px 8px rgba(0,196,196,0.35);">
					                ✏️ 지금 프로젝트 수정하기
					            </button>
					        <% } else if (isEditReq) { %>
					            <button type="button" disabled style="padding:7px 11px; border:1px solid #d0bfff; border-radius:6px; font-size:12px; font-weight:700; color:#7950f2; background:#f3f0ff; cursor:not-allowed;">
					                ⏳ 수정 승인 대기중
					            </button>
					        <% } else if (isCancelReq) { %>
					            <button type="button" disabled style="padding:7px 11px; border:1px solid #ffc9c9; border-radius:6px; font-size:12px; font-weight:700; color:#e03131; background:#fff5f5; cursor:not-allowed;">
					                ⏳ 취소 승인 대기중
					            </button>
					        <% } %>
					    <% } %>
					</div>
                </div>
            </div>
        <%  }
           } %>
    </div>

    <!-- ===================================================================
         탭 3: 나의 시청 기록
         =================================================================== -->
    <div class="mypage-tab-content" id="tab-history">
        <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:16px;">
            <p style="font-size:14px; color:#495057;">최근 상세 페이지를 방문하여 시청한 프로젝트 기록입니다.</p>
            <button type="button" onclick="clearMyWatchHistory()" style="padding:7px 14px; background:#fff; border:1px solid #ced4da; border-radius:8px; font-size:12.5px; font-weight:700; color:#e03131; cursor:pointer;">
                🗑️ 시청 기록 전체 삭제
            </button>
        </div>

        <div id="mypageWatchGrid" class="watch-grid"></div>
    </div>

    <!-- ===================================================================
         탭 4: 개인정보 수정 (비밀번호 인증 잠금 적용)
         =================================================================== -->
    <div class="mypage-tab-content" id="tab-profile">
        <% if (!profileVerified) { %>
            <div class="panel" style="max-width:480px; margin:30px auto; padding:36px; text-align:center;">
                <div style="font-size:42px; margin-bottom:12px;">🔒</div>
                <h3 style="font-size:19px; font-weight:900; margin-bottom:8px;">비밀번호 재확인</h3>
                <p style="font-size:13.5px; color:#868e96; margin-bottom:20px;">
                    회원님의 개인정보를 안전하게 보호하기 위해<br>현재 비밀번호를 다시 한 번 입력해 주세요.
                </p>

                <% if (request.getParameter("pwError") != null) { %>
                    <div style="color:#e03131; font-size:13px; font-weight:700; margin-bottom:16px; background:#fff5f5; padding:10px; border-radius:8px; border:1px solid #ffc9c9;">
                        <i class="fa-solid fa-circle-exclamation"></i> 비밀번호가 올바르지 않습니다. 다시 시도해 주세요.
                    </div>
                <% } %>

                <form action="MyPage.wa" method="post">
                    <input type="hidden" name="mode" value="verifyPassword">
                    <input type="hidden" name="tab" value="profile">
                    <input type="password" name="check_password" class="input-field" placeholder="현재 비밀번호 입력" required style="margin-bottom:14px; padding:13px 15px;" autofocus>
                    <button type="submit" class="btn-pay" style="margin-top:0;">비밀번호 확인</button>
                </form>
            </div>
        <% } else { %>
            <div class="panel" style="max-width:600px; margin:0 auto; padding:32px;">
                <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:6px;">
                    <h3>⚙️ 내 정보 및 기본 배송지 수정</h3>
                    <% if (isSocialUser) { %>
                        <span style="background:#fff3bf; color:#e67700; font-size:11.5px; font-weight:800; padding:3px 8px; border-radius:6px;">
                            🔗 <%= socialProvider %> 연동 계정
                        </span>
                    <% } else { %>
                        <span style="background:#e6fcf5; color:#0ca678; font-size:11.5px; font-weight:800; padding:3px 8px; border-radius:6px;">✔ 비밀번호 인증 완료</span>
                    <% } %>
                </div>
                <p style="font-size:13px; color:#868e96; margin-bottom:20px;">여기서 수정한 연락처와 주소는 주문서 작성 시 기본 배송지로 자동 입력됩니다.</p>

                <form action="MyPage.wa" method="post" onsubmit="return validateProfileForm();">
                    <input type="hidden" name="mode" value="updateProfile">

                    <label>아이디 (변경 불가)</label>
                    <input type="text" value="<%= userId %>" disabled style="background:#f1f3f5; color:#868e96;">

                    <label>이름 (닉네임) *</label>
                    <input type="text" name="name" id="mp_name" value="<%= userName %>" required>

                    <label>이메일 주소 *</label>
                    <input type="hidden" name="email" id="mp_email" value="<%= userEmail %>">
                    <div style="display:flex; align-items:center; gap:6px; margin-bottom:6px;">
                        <input type="text" id="mp_email_id" placeholder="이메일 아이디" style="flex:1; margin:0;" required>
                        <span style="font-weight:800; color:#495057;">@</span>
                        <select id="mp_email_domain" onchange="toggleCustomDomain('mp')" style="flex:1; margin:0;">
                            <option value="gmail.com">gmail.com</option>
                            <option value="naver.com">naver.com</option>
                            <option value="outlook.com">outlook.com</option>
                            <option value="daum.net">daum.net</option>
                            <option value="kakao.com">kakao.com</option>
                            <option value="DIRECT">직접 입력</option>
                        </select>
                    </div>
                    <input type="text" id="mp_email_custom" placeholder="도메인 직접 입력 (예: company.co.kr)" style="display:none; margin-bottom:10px;">

                    <label>연락처 (휴대폰 번호) *</label>
                    <input type="hidden" name="phone" id="mp_phone" value="<%= userPhone %>">
                    <div style="display:flex; align-items:center; gap:6px; margin-bottom:10px;">
                        <input type="text" value="010" readonly style="width:72px; text-align:center; background:#f1f3f5; color:#495057; font-weight:700; margin:0;">
                        <span style="font-weight:800; color:#868e96;">-</span>
                        <input type="text" id="mp_phone_mid" inputmode="numeric" maxlength="4" placeholder="0000"
                               oninput="onlyNum4(this, 'mp_phone_last')" style="flex:1; text-align:center; margin:0;" required>
                        <span style="font-weight:800; color:#868e96;">-</span>
                        <input type="text" id="mp_phone_last" inputmode="numeric" maxlength="4" placeholder="0000"
                               oninput="onlyNum4(this, null)" style="flex:1; text-align:center; margin:0;" required>
                    </div>

                    <label>기본 배송지 주소 *</label>
                    <div class="addr-row" style="margin-bottom:12px;">
                        <input type="text" name="address" id="mp_address" value="<%= userAddr %>" required>
                        <button type="button" class="btn-addr" onclick="findMyPageAddr()">우편번호 검색</button>
                    </div>

                    <% if (isSocialUser) { %>
                        <div style="margin-top:20px; padding:14px 16px; background:#f8f9fa; border:1px solid #e9ecef; border-radius:8px; font-size:13px; color:#495057;">
                            🔒 <strong><%= socialProvider %> 소셜 로그인 연동 계정</strong>입니다. 비밀번호는 해당 플랫폼에서 관리되므로 별도 변경이 필요하지 않습니다.
                        </div>
                    <% } else { %>
                        <div style="margin-top:20px; padding-top:16px; border-top:1px dashed #dee2e6;">
                            <label>새 비밀번호 (변경할 경우에만 입력)</label>
                            <input type="password" name="new_password" id="mp_pw1" placeholder="변경하지 않으려면 비워두세요">

                            <label>새 비밀번호 확인</label>
                            <input type="password" id="mp_pw2" placeholder="새 비밀번호 재입력">
                        </div>
                    <% } %>

                    <button type="submit" class="btn-pay" style="margin-top:24px;">개인정보 저장하기</button>
                </form>
                <div style="margin-top:28px; padding-top:18px; border-top:1px solid #f1f3f5; display:flex; justify-content:space-between; align-items:center;">
                    <span style="font-size:12.5px; color:#868e96;">S-M-L 서비스를 더 이상 이용하지 않으시나요?</span>
                    <button type="button" onclick="document.getElementById('withdrawModal').classList.add('active')"
                            style="background:none; border:1px solid #ffc9c9; color:#e03131; padding:7px 14px; border-radius:8px; font-size:12.5px; font-weight:800; cursor:pointer;">
                        회원 탈퇴
                    </button>
                </div>
            </div>
        <% } %>
    </div>
</div>
<!-- [모달 1] 관리자에게 수정 권한 신청 모달 -->
<div id="requestEditModal" class="modal-overlay">
    <div class="modal-box" style="max-width:440px;">
        <button type="button" class="modal-close" onclick="closeModalById('requestEditModal')">&times;</button>
        <h3 style="font-size:18px; font-weight:900; margin-bottom:6px;">✏️ 프로젝트 수정 권한 신청</h3>
        <p id="req_edit_target_title" style="font-size:13px; color:#868e96; margin-bottom:14px;"></p>
        <form action="MyPage.wa" method="post">
            <input type="hidden" name="mode" value="editProject">
            <input type="hidden" name="product_id" id="req_edit_proj_id">
            <label class="input-label">수정 요청 사유 (관리자 검토용) *</label>
            <textarea name="edit_reason" id="req_edit_reason" class="input-field" rows="3"
                      placeholder="예: 리워드 목표 금액 조정 및 프로젝트 종료일 연장을 위해 수정을 요청합니다." required style="margin-bottom:14px;"></textarea>
            <button type="submit" class="btn-pay" style="margin-top:0;">관리자에게 수정 권한 신청하기</button>
        </form>
    </div>
</div>

<!-- [모달 1-2] 관리자에게 취소 신청 모달 -->
<div id="requestCancelModal" class="modal-overlay">
    <div class="modal-box" style="max-width:440px;">
        <button type="button" class="modal-close" onclick="closeModalById('requestCancelModal')">&times;</button>
        <h3 style="font-size:18px; font-weight:900; margin-bottom:6px; color:#e03131;">🚫 프로젝트 취소 신청</h3>
        <p id="req_cancel_target_title" style="font-size:13px; color:#868e96; margin-bottom:14px;"></p>
        <form action="MyPage.wa" method="post">
            <input type="hidden" name="mode" value="cancelProject">
            <input type="hidden" name="product_id" id="req_cancel_proj_id">
            <label class="input-label">취소 요청 사유 (관리자 검토용) *</label>
            <textarea name="cancel_reason" id="req_cancel_reason" class="input-field" rows="3"
                      placeholder="예: 일정 및 제작 사정으로 인한 프로젝트 취소를 요청합니다." required style="margin-bottom:14px;"></textarea>
            <button type="submit" class="btn-pay" style="margin-top:0; background:#fa5252;">관리자에게 취소 신청하기</button>
        </form>
    </div>
</div>

<!-- [모달 2] 수정 권한 승인(EDIT_ALLOWED) 후 실제 프로젝트 수정 모달 (금액 · 종료일 동시 반영) -->
<div id="applyEditModal" class="modal-overlay">
    <div class="modal-box" style="max-width:520px;">
        <button type="button" class="modal-close" onclick="closeModalById('applyEditModal')">&times;</button>
        <h3 style="font-size:18px; font-weight:900; margin-bottom:6px; color:#087f5b;">🔓 프로젝트 수정 (관리자 권한 승인됨)</h3>
        <p style="font-size:12.5px; color:#868e96; margin-bottom:14px;">
            금액과 종료일을 수정하면 DB의 기존 값과 달성률·남은 기간이 즉시 동기화되며 변경 이력이 기록됩니다.
        </p>
        <form action="MyPage.wa" method="post">
            <input type="hidden" name="mode" value="applyEditProject">
            <input type="hidden" name="product_id" id="apply_proj_id">

            <label class="input-label">프로젝트 제목 *</label>
            <input type="text" name="edit_title" id="apply_proj_title" class="input-field" required style="margin-bottom:10px;">

            <label class="input-label">핵심 스토리 요약 *</label>
            <textarea name="edit_core_message" id="apply_proj_core" class="input-field" rows="3" required style="margin-bottom:10px;"></textarea>

            <div style="display:grid; grid-template-columns:1fr 1fr; gap:10px; margin-bottom:10px;">
                <div>
                    <label class="input-label">목표 펀딩 금액 (원) *</label>
                    <input type="number" name="edit_target_amount" id="apply_proj_target" class="input-field" min="10000" step="10000" required>
                </div>
                <div>
                    <label class="input-label">현재 펀딩 금액 (원) *</label>
                    <input type="number" name="edit_total_amount" id="apply_proj_total" class="input-field" min="0" step="1000" required>
                </div>
            </div>

            <div style="display:grid; grid-template-columns:1fr 1fr; gap:10px; margin-bottom:16px;">
                <div>
                    <label class="input-label">프로젝트 종료일 *</label>
                    <input type="date" name="edit_end_date" id="apply_proj_end_date" class="input-field" onchange="syncDaysFromEndDate()" required>
                </div>
                <div>
                    <label class="input-label">남은 기간 (자동 계산, 일)</label>
                    <input type="number" name="edit_remaining_day" id="apply_proj_rem_day" class="input-field" min="0" oninput="syncEndDateFromDays()" required>
                </div>
            </div>

            <button type="submit" class="btn-pay" style="margin-top:0; background:#00c4c4;">💾 수정 내용 DB에 즉시 반영하기</button>
        </form>
    </div>
</div>

<!-- [모달 3] 회원 탈퇴 확인 모달 -->
<div id="withdrawModal" class="modal-overlay">
    <div class="modal-box" style="max-width:440px;">
        <button type="button" class="modal-close" onclick="closeModalById('withdrawModal')">&times;</button>
        <h3 style="font-size:18px; font-weight:900; margin-bottom:8px; color:#e03131;">⚠️ 회원 탈퇴 안내</h3>
        <div style="background:#fff5f5; border:1px solid #ffc9c9; border-radius:10px; padding:12px 14px; font-size:12.5px; color:#c92a2a; line-height:1.6; margin-bottom:14px;">
            • 탈퇴 시 해당 계정으로는 다시 로그인할 수 없습니다.<br>
            • 기존 펀딩 참여·주문 내역은 전자상거래 법령에 따라 안전하게 보관됩니다.
        </div>
        <form action="MyPage.wa" method="post" onsubmit="return confirm('정말로 회원 탈퇴를 진행하시겠습니까?');">
            <input type="hidden" name="mode" value="withdraw">

            <label class="input-label">탈퇴 사유</label>
            <select name="withdraw_reason" class="input-field" style="margin-bottom:12px;">
                <option value="서비스 이용 빈도 감소">서비스 이용 빈도 감소</option>
                <option value="원하는 프로젝트 부족">원하는 프로젝트 부족</option>
                <option value="결제/배송 불편">결제 및 배송 이용 불편</option>
                <option value="개인정보 보호 우려">개인정보 보호 우려</option>
                <option value="기타 사유">기타 사유</option>
            </select>

            <label style="display:flex; align-items:center; gap:8px; font-size:13px; color:#495057; margin-bottom:16px; cursor:pointer;">
                <input type="checkbox" required style="width:16px; height:16px; accent-color:#e03131;">
                <span>위 안내 사항을 모두 확인했으며 탈퇴에 동의합니다.</span>
            </label>

            <div style="display:grid; grid-template-columns:1fr 1fr; gap:8px;">
                <button type="button" onclick="closeModalById('withdrawModal')" style="padding:12px; background:#f1f3f5; color:#495057; border:none; border-radius:8px; font-weight:800; cursor:pointer;">취소</button>
                <button type="submit" style="padding:12px; background:#e03131; color:#fff; border:none; border-radius:8px; font-weight:800; cursor:pointer;">탈퇴하기</button>
            </div>
        </form>
    </div>
</div>

<script>
window.addEventListener('DOMContentLoaded', () => {
    // URL 해시가 #defaultAddressSection 이거나 파라미터가 shipping이면 배송지 탭 오픈
    if (window.location.hash === '#defaultAddressSection') {
        switchMyTab('shipping');
    } else {
        switchMyTab('<%= initialTab %>');
    }
    loadMyWatchHistory();

    // 이미 localStorage에 저장된 상세 배송지가 있으면 입력창에 복원
    try {
        const saved = JSON.parse(localStorage.getItem('sml_default_shipping_addr') || 'null');
        if (saved) {
            if (saved.name && document.getElementById('def_name')) document.getElementById('def_name').value = saved.name;
            if (saved.phone && document.getElementById('def_phone')) document.getElementById('def_phone').value = saved.phone;
            if (saved.addr1 && document.getElementById('def_addr1')) document.getElementById('def_addr1').value = saved.addr1;
            if (saved.addr2 !== undefined && document.getElementById('def_addr2')) document.getElementById('def_addr2').value = saved.addr2;
            if (saved.req && document.getElementById('def_req')) document.getElementById('def_req').value = saved.req;
        }
    } catch (e) {}
});

function switchMyTab(tabName) {
    document.querySelectorAll('.mypage-tab-btn').forEach(btn => btn.classList.remove('active'));
    document.querySelectorAll('.mypage-tab-content').forEach(box => box.classList.remove('active'));

    const targetBtn = document.getElementById('btn-' + tabName);
    const targetBox = document.getElementById('tab-' + tabName);
    if (targetBtn && targetBox) {
        targetBtn.classList.add('active');
        targetBox.classList.add('active');

        // 주소창에 현재 탭(?tab=...) 반영 (페이지 이동 없이 URL만 갱신)
        const url = new URL(window.location.href);
        url.searchParams.set('tab', tabName);
        history.replaceState(null, '', url.toString());
    }
}

// [신규] 기본 배송지 탭의 우편번호 검색
function findDefaultShippingAddr() {
    new daum.Postcode({
        oncomplete: function(data) {
            const road = data.roadAddress || data.jibunAddress;
            document.getElementById('def_addr1').value = "(" + data.zonecode + ") " + road;
            document.getElementById('def_addr2').focus();
        }
    }).open();
}

// [신규] 기본 배송지 저장 시 localStorage에도 즉시 저장하여 주문서 체크박스와 100% 실시간 연동
function syncDefaultShippingToLocal() {
    const obj = {
        name: document.getElementById('def_name').value.trim(),
        phone: document.getElementById('def_phone').value.trim(),
        addr1: document.getElementById('def_addr1').value.trim(),
        addr2: document.getElementById('def_addr2').value.trim(),
        req: document.getElementById('def_req').value
    };
    localStorage.setItem('sml_default_shipping_addr', JSON.stringify(obj));
}

function loadMyWatchHistory() {
    const grid = document.getElementById('mypageWatchGrid');
    const statEl = document.getElementById('watchCountStat');
    let list = [];
    try {
        list = JSON.parse(localStorage.getItem('sml_recent_projects') || '[]');
    } catch (e) {
        list = [];
    }

    statEl.textContent = list.length + '건';

    if (list.length === 0) {
        grid.style.display = 'block';
        grid.innerHTML = `
            <div class="panel" style="padding:50px; text-align:center; color:#868e96;">
                아직 시청한 프로젝트 기록이 없습니다.<br>메인 페이지에서 관심 있는 프로젝트를 클릭해 보세요!<br><br>
                <a href="Main.wa" style="color:#00c4c4; font-weight:800;">프로젝트 구경하러 가기 →</a>
            </div>
        `;
        return;
    }

    grid.style.display = 'grid';
    grid.innerHTML = list.map(item => `
        <div class="card">
            <a href="Detail.wa?id=\${item.id}">
                <img src="\${item.thumb}" alt="\${item.title}" style="width:100%; aspect-ratio:4/3; object-fit:cover;" onerror="this.src='https://placehold.co/300x220/f1f3f5/adb5bd?text=S-M-L';">
                <div class="card-body">
                    <div style="font-size:11.5px; color:#00c4c4; font-weight:800; margin-bottom:4px;">최근 시청한 프로젝트</div>
                    <div class="card-title" style="font-size:14px; margin-bottom:10px;">\${item.title}</div>
                    <div style="font-size:14.5px; font-weight:900; color:#00c4c4;">\${item.rate ? item.rate + '% 달성' : '상세보기 →'}</div>
                </div>
            </a>
        </div>
    `).join('');
}

function clearMyWatchHistory() {
    if (confirm('나의 프로젝트 시청 기록을 모두 삭제하시겠습니까?')) {
        localStorage.removeItem('sml_recent_projects');
        loadMyWatchHistory();
    }
}

function findMyPageAddr() {
    new daum.Postcode({
        oncomplete: function(data) {
            document.getElementById('mp_address').value = "(" + data.zonecode + ") " + data.roadAddress + " ";
            document.getElementById('mp_address').focus();
        }
    }).open();
}

function validateProfileForm() {
    const pw1El = document.getElementById('mp_pw1');
    const pw2El = document.getElementById('mp_pw2');
    if (pw1El && pw2El && pw1El.value !== pw2El.value) {
        alert('새 비밀번호와 비밀번호 확인이 일치하지 않습니다.');
        return false;
    }
    const addrObj = {
        name: document.getElementById('mp_name').value.trim(),
        phone: document.getElementById('mp_phone').value.trim(),
        addr1: document.getElementById('mp_address').value.trim(),
        addr2: '',
        req: '문 앞에 놓아주세요'
    };
    localStorage.setItem('sml_default_shipping_addr', JSON.stringify(addrObj));
    return true;
}

function openEditProjectModal(id, title, coreMsg) {
    document.getElementById('edit_proj_id').value = id;
    document.getElementById('edit_proj_title').value = title;
    document.getElementById('edit_proj_core').value = coreMsg;
    document.getElementById('editProjectModal').classList.add('active');
}
function closeEditProjectModal() {
    document.getElementById('editProjectModal').classList.remove('active');
}

function openRequestEditModal(id, title) {
    document.getElementById('req_edit_proj_id').value = id;
    document.getElementById('req_edit_target_title').textContent = '대상 프로젝트: ' + title;
    document.getElementById('req_edit_reason').value = '';
    document.getElementById('requestEditModal').classList.add('active');
}

function openApplyEditModal(id, title, coreMsg, targetAmt, totalAmt, endDateStr, remDay) {
    document.getElementById('apply_proj_id').value = id;
    document.getElementById('apply_proj_title').value = title;
    document.getElementById('apply_proj_core').value = coreMsg;
    document.getElementById('apply_proj_target').value = targetAmt;
    document.getElementById('apply_proj_total').value = totalAmt;
    document.getElementById('apply_proj_end_date').value = endDateStr;
    document.getElementById('apply_proj_rem_day').value = remDay;
    document.getElementById('applyEditModal').classList.add('active');
}

function closeModalById(id) {
    const el = document.getElementById(id);
    if (el) el.classList.remove('active');
}

function syncDaysFromEndDate() {
    const val = document.getElementById('apply_proj_end_date').value;
    if (!val) return;
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    const target = new Date(val + 'T00:00:00');
    const diffDays = Math.max(0, Math.round((target - today) / (1000 * 60 * 60 * 24)));
    document.getElementById('apply_proj_rem_day').value = diffDays;
}

function syncEndDateFromDays() {
    const days = parseInt(document.getElementById('apply_proj_rem_day').value || '0', 10);
    const d = new Date();
    d.setDate(d.getDate() + Math.max(0, days));
    const yyyy = d.getFullYear();
    const mm = String(d.getMonth() + 1).padStart(2, '0');
    const dd = String(d.getDate()).padStart(2, '0');
    document.getElementById('apply_proj_end_date').value = yyyy + '-' + mm + '-' + dd;
}

function confirmCancelProject(form) {
    const reason = prompt('관리자에게 전달할 프로젝트 취소 사유를 입력해 주세요:', '일정 및 제작 사정으로 인한 프로젝트 취소 요청');
    if (reason === null) return false;
    form.querySelector('input[name="cancel_reason"]').value = reason.trim();
    return true;
}
//1) DOMContentLoaded 안쪽 맨 마지막 줄에 추가:
initEmailSplit('mp', '<%= userEmail %>');
initPhoneSplit('mp', '<%= userPhone %>');
initPhoneSplit('def', document.getElementById('def_phone') ? document.getElementById('def_phone').value : '<%= savedDefPhone %>');

// 2) 공통 유틸 함수 추가:
function onlyNum4(el, nextId) {
    el.value = el.value.replace(/[^0-9]/g, '').slice(0, 4);
    if (nextId && el.value.length === 4) {
        const nextEl = document.getElementById(nextId);
        if (nextEl) nextEl.focus();
    }
}

function toggleCustomDomain(prefix) {
    const sel = document.getElementById(prefix + '_email_domain');
    const custom = document.getElementById(prefix + '_email_custom');
    if (!sel || !custom) return;
    if (sel.value === 'DIRECT') {
        custom.style.display = 'block';
        custom.required = true;
    } else {
        custom.style.display = 'none';
        custom.required = false;
        custom.value = '';
    }
}

function initEmailSplit(prefix, fullEmail) {
    const idEl = document.getElementById(prefix + '_email_id');
    const domEl = document.getElementById(prefix + '_email_domain');
    const cusEl = document.getElementById(prefix + '_email_custom');
    if (!idEl || !domEl || !fullEmail || !fullEmail.includes('@')) return;

    const parts = fullEmail.split('@');
    idEl.value = parts[0];
    const domain = parts[1].toLowerCase();
    const options = Array.from(domEl.options).map(o => o.value);
    if (options.includes(domain)) {
        domEl.value = domain;
        toggleCustomDomain(prefix);
    } else {
        domEl.value = 'DIRECT';
        toggleCustomDomain(prefix);
        cusEl.value = domain;
    }
}

function initPhoneSplit(prefix, fullPhone) {
    const midEl = document.getElementById(prefix + '_phone_mid');
    const lastEl = document.getElementById(prefix + '_phone_last');
    if (!midEl || !lastEl || !fullPhone) return;

    const digits = fullPhone.replace(/[^0-9]/g, '');
    if (digits.length >= 11) {
        midEl.value = digits.slice(3, 7);
        lastEl.value = digits.slice(7, 11);
    } else if (digits.length === 10) {
        midEl.value = digits.slice(3, 6);
        lastEl.value = digits.slice(6, 10);
    }
}

// 3) 기존 syncDefaultShippingToLocal 교체:
function syncDefaultShippingToLocal() {
    const mid = document.getElementById('def_phone_mid').value.trim();
    const last = document.getElementById('def_phone_last').value.trim();
    if (mid.length !== 4 || last.length !== 4) {
        alert('수령인 연락처는 010 뒤 4자리씩 숫자로 입력해 주세요.');
        return false;
    }
    const fullPhone = '010-' + mid + '-' + last;
    document.getElementById('def_phone').value = fullPhone;

    const obj = {
        name: document.getElementById('def_name').value.trim(),
        phone: fullPhone,
        addr1: document.getElementById('def_addr1').value.trim(),
        addr2: document.getElementById('def_addr2').value.trim(),
        req: document.getElementById('def_req').value
    };
    localStorage.setItem('sml_default_shipping_addr', JSON.stringify(obj));
    return true;
}

// 4) 기존 validateProfileForm 교체:
function validateProfileForm() {
    const pw1El = document.getElementById('mp_pw1');
    const pw2El = document.getElementById('mp_pw2');
    if (pw1El && pw2El && pw1El.value !== pw2El.value) {
        alert('새 비밀번호와 비밀번호 확인이 일치하지 않습니다.');
        return false;
    }

    const emailId = document.getElementById('mp_email_id').value.trim();
    const selDomain = document.getElementById('mp_email_domain').value;
    const domain = (selDomain === 'DIRECT')
        ? document.getElementById('mp_email_custom').value.trim()
        : selDomain;
    if (!emailId || !domain || !domain.includes('.')) {
        alert('올바른 이메일 주소를 입력해 주세요.');
        return false;
    }
    document.getElementById('mp_email').value = emailId + '@' + domain;

    const mid = document.getElementById('mp_phone_mid').value.trim();
    const last = document.getElementById('mp_phone_last').value.trim();
    if (mid.length !== 4 || last.length !== 4) {
        alert('연락처는 010 뒤 4자리씩 숫자로 입력해 주세요.');
        return false;
    }
    const fullPhone = '010-' + mid + '-' + last;
    document.getElementById('mp_phone').value = fullPhone;

    const addrObj = {
        name: document.getElementById('mp_name').value.trim(),
        phone: fullPhone,
        addr1: document.getElementById('mp_address').value.trim(),
        addr2: '',
        req: '문 앞에 놓아주세요'
    };
    localStorage.setItem('sml_default_shipping_addr', JSON.stringify(addrObj));
    return true;
}

</script>
<%@ include file="wadiz_footer.jsp" %>
</body>
</html>
