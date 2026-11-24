<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.text.NumberFormat, wadiz.product.dto.ProductDTO" %>
<%
    ProductDTO p = (ProductDTO) request.getAttribute("project");
    if (p == null) { response.sendRedirect("MyPage.wa?tab=projects"); return; }

    List<String[]> customers = (List<String[]>) request.getAttribute("customers");
    List<String[]> quantities = (List<String[]>) request.getAttribute("quantities");
    List<String[]> boardList = (List<String[]>) request.getAttribute("boardList");
    String[] metaInfo = (String[]) request.getAttribute("metaInfo");
    List<String> viewLogs = (List<String>) request.getAttribute("viewLogs");
    String customStory = (String) request.getAttribute("customStory");
    List<String[]> newsList = (List<String[]>) request.getAttribute("newsList");

    int viewCount = (Integer) request.getAttribute("viewCount");
    long grossFunding = (Long) request.getAttribute("grossFunding");
    long platformFee = (Long) request.getAttribute("platformFee");
    long sellerPayout = (Long) request.getAttribute("sellerPayout");
    long projectedGross = (Long) request.getAttribute("projectedGross");
    long projectedNet = (Long) request.getAttribute("projectedNet");
    int totalProdQty = (Integer) request.getAttribute("totalProdQty");
    int validOrderCount = (Integer) request.getAttribute("validOrderCount");
    double conversionRate = (Double) request.getAttribute("conversionRate");

    NumberFormat nf = NumberFormat.getInstance();
    String msg = request.getParameter("msg");
    String initTab = request.getParameter("tab") != null ? request.getParameter("tab") : "funding";
    String st = p.getStatus() != null ? p.getStatus() : "APPROVED";
%>
<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>S-M-L 판매자 관제 센터 - <%= p.getTitle() %></title>
    <link rel="stylesheet" as="style" crossorigin href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/static/pretendard.min.css" />
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <style>
        * { box-sizing: border-box; margin: 0; padding: 0; font-family: 'Pretendard', sans-serif; }
        body { background: #f1f3f5; color: #212529; min-height: 100vh; display: flex; flex-direction: column; }

        .mk-topbar {
            height: 58px; background: #141923; color: #fff;
            display: flex; align-items: center; justify-content: space-between;
            padding: 0 24px; border-bottom: 1px solid #252f3f; position: sticky; top: 0; z-index: 100;
        }
        .mk-brand { display: flex; align-items: center; gap: 10px; font-weight: 900; font-size: 16px; color: #fff; text-decoration: none; }
        .mk-brand-badge { background: #0ca678; color: #fff; font-size: 11px; padding: 3px 9px; border-radius: 20px; font-weight: 800; }
        .mk-top-links { display: flex; gap: 16px; align-items: center; font-size: 13px; }
        .mk-top-links a { color: #cbd5e1; text-decoration: none; font-weight: 700; }
        .mk-top-links a:hover { color: #00c4c4; }

        .mk-shell { display: flex; flex: 1; min-height: calc(100vh - 58px); }
        .mk-sidebar {
            width: 268px; background: #18202c; color: #94a3b8;
            padding: 20px 14px; flex-shrink: 0; border-right: 1px solid #252f3f;
        }
        .mk-nav-group { font-size: 11px; font-weight: 800; color: #64748b; padding: 14px 10px 6px; letter-spacing: 0.5px; }
        .mk-nav-btn {
            width: 100%; display: flex; align-items: center; justify-content: space-between; gap: 8px;
            padding: 11px 12px; margin-bottom: 4px; border: none; border-radius: 10px;
            background: transparent; color: #cbd5e1; font-size: 13px; font-weight: 700;
            cursor: pointer; text-align: left; transition: all 0.15s; white-space: nowrap;
        }
        .mk-nav-btn > span:first-child { white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
        .mk-nav-btn:hover { background: rgba(255,255,255,0.06); color: #fff; }
        .mk-nav-btn.active { background: #233044; color: #00e5e5; border-left: 3px solid #00c4c4; }
        .mk-nav-badge { flex-shrink: 0; background: #0f172a; color: #94a3b8; font-size: 11px; padding: 2px 7px; border-radius: 12px; font-weight: 800; }
        .mk-nav-btn.active .mk-nav-badge { background: #0ca678; color: #fff; }

        .mk-main { flex: 1; padding: 26px 30px; min-width: 0; }
        .mk-banner {
            background: linear-gradient(135deg, #162235 0%, #1e3a4c 100%);
            color: #fff; border-radius: 14px; padding: 20px 24px; margin-bottom: 22px;
            display: flex; align-items: center; gap: 18px; flex-wrap: wrap;
        }
        .mk-banner img { width: 88px; height: 66px; border-radius: 10px; object-fit: cover; border: 2px solid rgba(255,255,255,0.2); }
        .mk-alert { background: #e6fcf5; color: #087f5b; border: 1px solid #96f2d7; padding: 12px 16px; border-radius: 10px; font-weight: 800; font-size: 13.5px; margin-bottom: 18px; }

        .mk-pane { display: none; }
        .mk-pane.active { display: block; }
        .mk-sec-title { font-size: 19px; font-weight: 900; color: #1e293b; margin-bottom: 16px; display: flex; align-items: center; gap: 8px; }

        .mk-kpi-grid { display: grid; grid-template-columns: repeat(4, 1fr); gap: 14px; margin-bottom: 16px; }
        .mk-kpi-card { background: #fff; border: 1px solid #e2e8f0; border-radius: 12px; padding: 18px 20px; }
        .mk-kpi-label { font-size: 12px; font-weight: 700; color: #64748b; margin-bottom: 8px; }
        .mk-kpi-val { font-size: 21px; font-weight: 900; color: #0f172a; }
        .mk-kpi-sub { font-size: 11.5px; color: #94a3b8; margin-top: 4px; }

        .mk-card { background: #fff; border: 1px solid #e2e8f0; border-radius: 12px; padding: 22px; margin-bottom: 18px; }
        .mk-card h3 { font-size: 15.5px; font-weight: 900; color: #1e293b; margin-bottom: 14px; }

        .mk-table { width: 100%; border-collapse: collapse; font-size: 13px; }
        .mk-table th { background: #f8fafc; color: #475569; font-weight: 800; text-align: left; padding: 11px 12px; border-bottom: 2px solid #e2e8f0; white-space: nowrap; }
        .mk-table td { padding: 11px 12px; border-bottom: 1px solid #f1f5f9; color: #1e293b; }

        .mk-input, .mk-textarea { width: 100%; padding: 10px 12px; border: 1px solid #cbd5e1; border-radius: 8px; font-size: 13.5px; margin-top: 4px; margin-bottom: 12px; }
        .mk-label { font-size: 12.5px; font-weight: 800; color: #334155; display: block; }
        .mk-btn-primary { width: 100%; padding: 12px; background: #00c4c4; color: #fff; border: none; border-radius: 8px; font-weight: 800; font-size: 14px; cursor: pointer; }
        .mk-btn-dark { width: 100%; padding: 11px; background: #1e293b; color: #fff; border: none; border-radius: 8px; font-weight: 800; font-size: 13.5px; cursor: pointer; }
        .mk-btn-danger { width: 100%; padding: 11px; background: #e03131; color: #fff; border: none; border-radius: 8px; font-weight: 800; font-size: 13.5px; cursor: pointer; }

        .ship-select { padding: 5px 8px; border-radius: 6px; font-size: 12px; font-weight: 800; border: 1px solid #cbd5e1; cursor: pointer; }
        .ship-select.FUNDING { background: #e6fcf5; color: #0ca678; border-color: #96f2d7; }
        .ship-select.SHIPPING { background: #e7f5ff; color: #1971c2; border-color: #a5d8ff; }
        .ship-select.DELIVERED { background: #f3f0ff; color: #6741d9; border-color: #d0bfff; }

        @media (max-width: 900px) {
            .mk-topbar {
                height: auto;
                padding: 12px 14px;
                flex-wrap: wrap;
                gap: 8px;
            }
            .mk-top-links {
                width: 100%;
                justify-content: space-between;
                font-size: 12px;
                padding-top: 6px;
                border-top: 1px solid #252f3f;
            }
            .mk-shell { flex-direction: column; }
            .mk-sidebar {
                width: 100%;
                display: flex;
                flex-wrap: wrap;
                gap: 6px;
                padding: 12px;
            }
            .mk-nav-group { display: none; }
            .mk-nav-btn { width: auto; flex: 1 1 46%; font-size: 12px; padding: 9px 10px; }
            .mk-main { padding: 16px 14px; }
            .mk-banner { padding: 16px; }
            .mk-kpi-grid { grid-template-columns: repeat(2, 1fr) !important; gap: 10px; }
            .mk-kpi-val { font-size: 17px; }
            .mk-card { padding: 16px 14px; }
            /* 상품 정보 업데이트 & 관리자 승인 2단 그리드 -> 모바일 1단 전환 */
            #pane-update > div[style*="grid-template-columns"],
            #pane-approval > div[style*="grid-template-columns"] {
                grid-template-columns: 1fr !important;
            }
            #custSearchInput { width: 100% !important; }
        }
    </style>
</head>
<body>

<header class="mk-topbar">
    <a href="MakerManage.wa?id=<%= p.getId() %>" class="mk-brand">
        <i class="fa-solid fa-chart-line" style="color:#00c4c4;"></i>
        S-M-L 판매자 관제 센터
        <span class="mk-brand-badge">3대 분류 · 7개 메뉴</span>
    </a>
    <div class="mk-top-links">
        <a href="Detail.wa?id=<%= p.getId() %>"><i class="fa-solid fa-eye"></i> 내 상품 보기</a>
        <a href="MyPage.wa?tab=projects"><i class="fa-solid fa-folder-open"></i> 내 프로젝트 목록</a>
        <a href="Main.wa"><i class="fa-solid fa-store"></i> 메인 스토어</a>
    </div>
</header>

<div class="mk-shell">
    <aside class="mk-sidebar">
        <div class="mk-nav-group">1. 업무</div>
        <button type="button" class="mk-nav-btn" id="nav-funding" onclick="switchMakerTab('funding')">
            <span><i class="fa-solid fa-rocket" style="width:18px;"></i> 프로젝트 펀딩 현황</span>
            <span class="mk-nav-badge">D-<%= Math.max(0, p.getRemainingDay()) %></span>
        </button>
        <button type="button" class="mk-nav-btn" id="nav-payments" onclick="switchMakerTab('payments')">
            <span><i class="fa-solid fa-credit-card" style="width:18px;"></i> 결제 / 환불</span>
        </button>
        <button type="button" class="mk-nav-btn" id="nav-update" onclick="switchMakerTab('update')">
            <span><i class="fa-solid fa-wand-magic-sparkles" style="width:18px;"></i> 상품 정보 업데이트</span>
            <span class="mk-nav-badge">즉시반영</span>
        </button>

        <div class="mk-nav-group">2. 관리</div>
        <button type="button" class="mk-nav-btn" id="nav-customers" onclick="switchMakerTab('customers')">
            <span><i class="fa-solid fa-users" style="width:18px;"></i> 고객 정보 관리</span>
            <span class="mk-nav-badge"><%= customers != null ? customers.size() : 0 %></span>
        </button>
        <button type="button" class="mk-nav-btn" id="nav-board" onclick="switchMakerTab('board')">
            <span><i class="fa-solid fa-comments" style="width:18px;"></i> 문의 및 상품 리뷰 관리</span>
            <span class="mk-nav-badge"><%= boardList != null ? boardList.size() : 0 %></span>
        </button>

        <div class="mk-nav-group">3. 분석 · 승인</div>
        <button type="button" class="mk-nav-btn" id="nav-approval" onclick="switchMakerTab('approval')">
            <span><i class="fa-solid fa-file-signature" style="width:18px;"></i> 관리자 승인 (수정·취소)</span>
            <span class="mk-nav-badge"><%= st %></span>
        </button>
        <button type="button" class="mk-nav-btn" id="nav-logs" onclick="switchMakerTab('logs')">
            <span><i class="fa-solid fa-server" style="width:18px;"></i> 열람 횟수 및 로그 기록</span>
            <span class="mk-nav-badge"><%= viewCount %>회</span>
        </button>
    </aside>

    <main class="mk-main">
        <% if ("imgSaved".equals(msg)) { %><div class="mk-alert">🖼️ 대표 이미지가 즉시 변경되었습니다.</div><% } %>
        <% if ("storySaved".equals(msg)) { %><div class="mk-alert">📖 상세 페이지 스토리가 즉시 저장되었습니다.</div><% } %>
        <% if ("newsAdded".equals(msg)) { %><div class="mk-alert">📣 새소식이 상세 페이지에 등록되었습니다.</div><% } %>
        <% if ("newsDeleted".equals(msg)) { %><div class="mk-alert">🗑️ 선택한 새소식이 삭제되었습니다.</div><% } %>
        <% if ("editReq".equals(msg)) { %><div class="mk-alert">✏️ 관리자에게 프로젝트 수정 신청이 접수되었습니다.</div><% } %>
        <% if ("cancelReq".equals(msg)) { %><div class="mk-alert">🚫 관리자에게 프로젝트 취소 신청이 접수되었습니다.</div><% } %>
        <% if ("replyDone".equals(msg)) { %><div class="mk-alert">💬 메이커 답변이 정상 등록되었습니다.</div><% } %>
        <% if ("shipSaved".equals(msg)) { %><div class="mk-alert">🚚 고객 주문의 진행/배송 상태가 변경되었습니다.</div><% } %>

        <!-- 상단 프로젝트 관제 배너 -->
        <div class="mk-banner">
            <img src="<%= p.getThumbnailUrl() %>" alt="썸네일" onerror="this.src='https://placehold.co/200x150/1e293b/94a3b8?text=S-M-L';">
            <div style="flex:1; min-width:240px;">
                <div style="font-size:12px; color:#38bdf8; font-weight:800; margin-bottom:4px;">
                    프로젝트 #<%= p.getId() %> · <%= p.getCategory() %> · 상태: <%= st %>
                </div>
                <h2 style="font-size:19px; font-weight:900; margin-bottom:4px;"><%= p.getTitle() %></h2>
                <div style="font-size:12.5px; color:#cbd5e1;">
                    목표 금액 <%= nf.format(p.getTargetAmount()) %>원 · 현재 달성률 <strong style="color:#00e5e5;"><%= nf.format(p.getAchievementRate()) %>%</strong> · 마감까지 <strong>D-<%= Math.max(0, p.getRemainingDay()) %>일</strong>
                </div>
            </div>
        </div>

        <% if (request.getAttribute("paymentRows") != null) { %>
        <section class="mk-pane" id="pane-payments">
            <jsp:include page="maker_payments.jsp" />
        </section>
        <% } %>
        <!-- [탭 1] 프로젝트 펀딩 현황 (펀딩 현황 + 매출·순수익·예상수익 통합) -->
        <section class="mk-pane" id="pane-funding">
            <div class="mk-sec-title"><i class="fa-solid fa-rocket" style="color:#00c4c4;"></i> 프로젝트 펀딩 및 수익 현황</div>

            <!-- 1줄: 펀딩 현황 KPI -->
            <div class="mk-kpi-grid">
                <div class="mk-kpi-card">
                    <div class="mk-kpi-label">현재 달성률</div>
                    <div class="mk-kpi-val" style="color:#00c4c4;"><%= nf.format(p.getAchievementRate()) %>%</div>
                    <div class="mk-kpi-sub">목표 <%= nf.format(p.getTargetAmount()) %>원</div>
                </div>
                <div class="mk-kpi-card">
                    <div class="mk-kpi-label">총 매출액 (100%)</div>
                    <div class="mk-kpi-val"><%= nf.format(grossFunding) %>원</div>
                    <div class="mk-kpi-sub">유효 주문 <%= validOrderCount %>건</div>
                </div>
                <div class="mk-kpi-card">
                    <div class="mk-kpi-label">제작 필요 총 수량</div>
                    <div class="mk-kpi-val" style="color:#1971c2;"><%= totalProdQty %>개</div>
                    <div class="mk-kpi-sub">취소/실패 건 제외</div>
                </div>
                <div class="mk-kpi-card">
                    <div class="mk-kpi-label">마감 잔여일</div>
                    <div class="mk-kpi-val" style="color:#e03131;">D-<%= Math.max(0, p.getRemainingDay()) %></div>
                    <div class="mk-kpi-sub">심사 상태: <%= st %></div>
                </div>
            </div>

            <!-- 2줄: 수익 정산 KPI (20% / 80% / 종료일 예상) -->
            <div class="mk-kpi-grid" style="grid-template-columns:repeat(3, 1fr);">
                <div class="mk-kpi-card">
                    <div class="mk-kpi-label">플랫폼 수수료 (20%)</div>
                    <div class="mk-kpi-val" style="color:#e03131;">-<%= nf.format(platformFee) %>원</div>
                    <div class="mk-kpi-sub">관리자 플랫폼 정산분</div>
                </div>
                <div class="mk-kpi-card" style="border:1.5px solid #00c4c4; background:#f0fdfa;">
                    <div class="mk-kpi-label" style="color:#0ca678;">현재 순수익 (판매자 80%)</div>
                    <div class="mk-kpi-val" style="color:#0ca678;"><%= nf.format(sellerPayout) %>원</div>
                    <div class="mk-kpi-sub">수수료 차감 후 실수령액</div>
                </div>
                <div class="mk-kpi-card" style="border:1.5px solid #3b82f6; background:#eff6ff;">
                    <div class="mk-kpi-label" style="color:#1d4ed8;">펀딩 종료일 예상 순수익 (80%)</div>
                    <div class="mk-kpi-val" style="color:#1d4ed8;"><%= nf.format(projectedNet) %>원</div>
                    <div class="mk-kpi-sub">예상 총매출 <%= nf.format(projectedGross) %>원 기준</div>
                </div>
            </div>

            <div class="mk-card">
                <h3>📦 리워드 옵션별 제작 필요 수량 집계</h3>
                <% if (quantities == null || quantities.isEmpty()) { %>
                    <p style="color:#64748b; font-size:13.5px;">아직 결제 완료된 제작 수량이 없습니다.</p>
                <% } else { %>
                    <table class="mk-table">
                        <tr><th>리워드 옵션명</th><th>주문 건수</th><th>제작 필요 수량</th><th>옵션 매출액</th></tr>
                        <% for (String[] q : quantities) { %>
                            <tr>
                                <td><strong><%= q[0] %></strong></td>
                                <td><%= q[2] %>건</td>
                                <td><strong style="color:#00c4c4; font-size:15px;"><%= q[1] %>개</strong></td>
                                <td><%= nf.format(Long.parseLong(q[3])) %>원</td>
                            </tr>
                        <% } %>
                    </table>
                <% } %>
            </div>

            <div class="mk-card">
                <h3>📊 정산 구조 요약 (플랫폼 20% / 판매자 80%)</h3>
                <table class="mk-table">
                    <tr><th>항목</th><th>비율</th><th>현재 확정 금액</th><th>종료일 예상 금액 (D-<%= Math.max(0, p.getRemainingDay()) %> 반영)</th></tr>
                    <tr><td>전체 펀딩 매출</td><td>100%</td><td><strong><%= nf.format(grossFunding) %>원</strong></td><td><%= nf.format(projectedGross) %>원</td></tr>
                    <tr><td>플랫폼 운영 수수료</td><td>20%</td><td style="color:#e03131;">-<%= nf.format(platformFee) %>원</td><td style="color:#e03131;">-<%= nf.format(projectedGross - projectedNet) %>원</td></tr>
                    <tr style="background:#f0fdfa;"><td><strong>판매자 최종 정산액</strong></td><td><strong>80%</strong></td><td><strong style="color:#0ca678;"><%= nf.format(sellerPayout) %>원</strong></td><td><strong style="color:#1d4ed8;"><%= nf.format(projectedNet) %>원</strong></td></tr>
                </table>
            </div>
        </section>

        <!-- [탭 2] 상품 정보 업데이트 (관리자 승인 없이 즉시 반영) -->
        <section class="mk-pane" id="pane-update">
            <div class="mk-sec-title"><i class="fa-solid fa-wand-magic-sparkles" style="color:#0ca678;"></i> 상품 정보 업데이트 (내용 즉시 변경)</div>

            <div class="mk-card">
                <h3>🖼️ 대표 이미지 즉시 변경</h3>
                <form action="MakerManage.wa?id=<%= p.getId() %>" method="post" style="display:flex; gap:10px; align-items:flex-end; flex-wrap:wrap;">
                    <input type="hidden" name="mode" value="updateImage">
                    <div style="flex:1; min-width:260px;">
                        <label class="mk-label">새 이미지 URL</label>
                        <input type="text" name="thumbnail_url" class="mk-input" style="margin-bottom:0;" value="<%= p.getThumbnailUrl() %>" required>
                    </div>
                    <button type="submit" class="mk-btn-dark" style="width:auto; padding:11px 22px;">이미지 즉시 변경</button>
                </form>
            </div>

            <div style="display:grid; grid-template-columns:1fr 1fr; gap:18px;">
                <div class="mk-card" style="margin:0;">
                    <h3>📖 상세 페이지 스토리 본문 수정</h3>
                    <form action="MakerManage.wa?id=<%= p.getId() %>" method="post">
                        <input type="hidden" name="mode" value="saveStory">
                        <label class="mk-label">스토리 본문 내용 (상세 페이지 [스토리] 탭에 즉시 반영)</label>
                        <textarea name="story_content" class="mk-textarea" rows="8" placeholder="서포터들에게 전하고 싶은 프로젝트 스토리를 자유롭게 작성하세요." required><%= customStory != null ? customStory : "" %></textarea>
                        <button type="submit" class="mk-btn-primary">📖 스토리 즉시 저장하기</button>
                    </form>
                </div>

                <div class="mk-card" style="margin:0;">
                    <h3>📣 상세 페이지 새소식 등록 · 관리 (<%= newsList != null ? newsList.size() : 0 %>건)</h3>
                    <form action="MakerManage.wa?id=<%= p.getId() %>" method="post" style="margin-bottom:14px; padding-bottom:14px; border-bottom:1px solid #e2e8f0;">
                        <input type="hidden" name="mode" value="addNews">
                        <div style="display:flex; gap:8px;">
                            <select name="news_category" class="mk-input" style="width:125px;">
                                <option value="🎁 이벤트">🎁 이벤트</option>
                                <option value="🏭 생산공지">🏭 생산공지</option>
                                <option value="📢 안내사항">📢 안내사항</option>
                            </select>
                            <input type="text" name="news_title" class="mk-input" style="flex:1;" placeholder="새소식 제목 입력" required>
                        </div>
                        <textarea name="news_content" class="mk-textarea" rows="3" placeholder="새소식 본문 내용을 입력하세요." required></textarea>
                        <button type="submit" class="mk-btn-dark">📣 새소식 즉시 등록하기</button>
                    </form>

                    <% if (newsList != null && !newsList.isEmpty()) {
                        for (String[] n : newsList) { %>
                        <div style="display:flex; justify-content:space-between; align-items:center; padding:8px 0; border-bottom:1px solid #f1f5f9; font-size:13px;">
                            <div>
                                <span style="font-weight:800; color:#0ca678; margin-right:6px;">[<%= n[1] %>]</span>
                                <strong><%= n[2] %></strong>
                                <span style="font-size:11.5px; color:#94a3b8; margin-left:6px;"><%= n[4] %></span>
                            </div>
                            <form action="MakerManage.wa?id=<%= p.getId() %>" method="post" onsubmit="return confirm('이 새소식을 삭제할까요?');">
                                <input type="hidden" name="mode" value="deleteNews">
                                <input type="hidden" name="news_id" value="<%= n[0] %>">
                                <button type="submit" style="padding:3px 8px; border:1px solid #ffc9c9; background:#fff5f5; color:#e03131; border-radius:6px; font-size:11.5px; cursor:pointer;">삭제</button>
                            </form>
                        </div>
                    <%  }
                       } %>
                </div>
            </div>
        </section>

        <!-- [탭 3] 고객 정보 관리 (펀딩 중 / 배송중 / 배송완료 3단계 상태 관리) -->
        <section class="mk-pane" id="pane-customers">
            <div class="mk-sec-title"><i class="fa-solid fa-users" style="color:#3b82f6;"></i> 고객 정보 및 배송지 관리</div>
            <div class="mk-card">
                <div style="display:flex; justify-content:space-between; align-items:center; flex-wrap:wrap; gap:10px; margin-bottom:16px;">
                    <h3 style="margin:0;">👥 펀딩 결제 고객 목록 (<span id="custVisibleCnt"><%= customers != null ? customers.size() : 0 %></span>건)</h3>
                    <div style="display:flex; gap:8px; flex-wrap:wrap; align-items:center;">
                        <select id="custStatusFilter" onchange="filterCustomers()" style="padding:8px 12px; border:1px solid #cbd5e1; border-radius:8px; font-size:13px; font-weight:700;">
                            <option value="ALL">전체 상태</option>
                            <option value="FUNDING">펀딩 중</option>
                            <option value="SHIPPING">배송중</option>
                            <option value="DELIVERED">배송완료</option>
                            <option value="CANCELED">취소됨</option>
                        </select>
                        <input type="text" id="custSearchInput" oninput="filterCustomers()" placeholder="이름, 전화번호, 주소, 옵션 검색..."
                               style="padding:8px 12px; border:1px solid #cbd5e1; border-radius:8px; font-size:13px; width:230px;">
                        <button type="button" onclick="exportCustomersCSV()"
                                style="padding:8px 14px; background:#0ca678; color:#fff; border:none; border-radius:8px; font-size:12.5px; font-weight:800; cursor:pointer; white-space:nowrap;">
                            <i class="fa-solid fa-file-excel"></i> 배송목록 CSV 저장
                        </button>
                    </div>
                </div>
                <% if (customers == null || customers.isEmpty()) { %>
                    <p style="color:#64748b; font-size:13.5px;">아직 펀딩에 참여한 고객이 없습니다.</p>
                <% } else { %>
                    <div style="overflow-x:auto;">
                        <table class="mk-table" id="customerTable">
                            <thead>
                                <tr>
                                    <th>주문번호</th><th>고객명</th><th>아이디</th><th>전화번호</th>
                                    <th>배송지 주소</th><th>배송 메모</th><th>선택 옵션</th><th>수량</th><th>결제액</th><th>상태</th>
                                </tr>
                            </thead>
                            <tbody>
                            <% for (String[] c : customers) {
                                boolean isCan = "CANCEL".equalsIgnoreCase(c[9]) || "CANCELED".equalsIgnoreCase(c[9]);
                                String shipSt = (c.length > 11 && c[11] != null) ? c[11] : "FUNDING";
                                String rowStatus = isCan ? "CANCELED" : shipSt;

                                String rawAddr = c[7] != null ? c[7] : "-";
                                String pureAddr = rawAddr;
                                String deliveryMemo = "-";
                                int memoIdx = rawAddr.indexOf("[배송메모:");
                                if (memoIdx != -1) {
                                    pureAddr = rawAddr.substring(0, memoIdx).trim();
                                    int endIdx = rawAddr.indexOf("]", memoIdx);
                                    deliveryMemo = (endIdx != -1) ? rawAddr.substring(memoIdx + 6, endIdx).trim() : rawAddr.substring(memoIdx + 6).trim();
                                    if (deliveryMemo.isEmpty()) deliveryMemo = "-";
                                }

                                String addrMain = pureAddr;
                                String addrZip = "";
                                if (pureAddr.startsWith("(") && pureAddr.indexOf(")") > 0) {
                                    int closeZip = pureAddr.indexOf(")");
                                    addrZip = pureAddr.substring(0, closeZip + 1).trim();
                                    addrMain = pureAddr.substring(closeZip + 1).trim();
                                }
                                String safeAddr = pureAddr.replace("'", "\\'");

                                String rawOpt = c[2] != null ? c[2] : "-";
                                String optMain = rawOpt;
                                String optSub = "";
                                int optParen = rawOpt.lastIndexOf("(");
                                if (optParen > 0 && rawOpt.endsWith(")")) {
                                    optMain = rawOpt.substring(0, optParen).trim();
                                    optSub = rawOpt.substring(optParen).trim();
                                }
                            %>
                                <tr class="cust-row" data-status="<%= rowStatus %>" style="<%= isCan ? "opacity:0.55; background:#f8fafc;" : "" %>">
                                    <td style="white-space:nowrap;">#<%= c[0] %></td>
                                    <td style="white-space:nowrap;"><strong><%= c[5] %></strong></td>
                                    <td style="white-space:nowrap; color:#64748b;"><%= c[1] %></td>
                                    <td style="white-space:nowrap;"><%= c[6] %></td>
                                    <td style="min-width:220px;">
                                        <div><%= addrMain %></div>
                                        <div style="margin-top:3px; display:flex; align-items:center; gap:6px;">
                                            <% if (!addrZip.isEmpty()) { %>
                                                <span style="font-size:12px; color:#64748b; font-weight:700;"><%= addrZip %></span>
                                            <% } %>
                                            <button type="button" onclick="copyText('<%= safeAddr %>')" title="주소 복사"
                                                    style="padding:1px 6px; font-size:11px; border:1px solid #cbd5e1; background:#fff; border-radius:4px; cursor:pointer; white-space:nowrap;">복사</button>
                                        </div>
                                    </td>
                                    <td style="min-width:130px; color:#475569;"><%= deliveryMemo %></td>
                                    <td style="min-width:190px;">
                                        <div><%= optMain %></div>
                                        <% if (!optSub.isEmpty()) { %>
                                            <div style="font-size:12px; color:#0ca678; font-weight:700; margin-top:2px; white-space:nowrap;"><%= optSub %></div>
                                        <% } %>
                                    </td>
                                    <td style="white-space:nowrap; text-align:center;"><strong style="color:#00c4c4;"><%= c[3] %>개</strong></td>
                                    <td style="white-space:nowrap;"><%= nf.format(Long.parseLong(c[4])) %>원</td>
                                    <td style="white-space:nowrap;">
                                        <% if (isCan) { %>
                                            <strong style="color:#868e96;">취소됨</strong>
                                        <% } else { %>
                                            <form action="MakerManage.wa?id=<%= p.getId() %>" method="post" style="margin:0;">
                                                <input type="hidden" name="mode" value="updateShipStatus">
                                                <input type="hidden" name="order_id" value="<%= c[0] %>">
                                                <select name="ship_status" class="ship-select <%= shipSt %>" onchange="this.form.submit()">
                                                    <option value="FUNDING" <%= "FUNDING".equals(shipSt) ? "selected" : "" %>>펀딩 중</option>
                                                    <option value="SHIPPING" <%= "SHIPPING".equals(shipSt) ? "selected" : "" %>>배송중</option>
                                                    <option value="DELIVERED" <%= "DELIVERED".equals(shipSt) ? "selected" : "" %>>배송완료</option>
                                                </select>
                                            </form>
                                        <% } %>
                                    </td>
                                </tr>
                            <% } %>
                            </tbody>
                        </table>
                    </div>
                <% } %>
            </div>
        </section>

        <!-- [탭 4] 문의 및 상품 리뷰 관리 -->
        <section class="mk-pane" id="pane-board">
            <div class="mk-sec-title"><i class="fa-solid fa-comments" style="color:#f59f00;"></i> 1:1 문의 및 내 상품 리뷰 관리</div>
            <div class="mk-card">
                <h3>💬 서포터 문의 · 리뷰 통합 관리 (<%= boardList != null ? boardList.size() : 0 %>건)</h3>
                <% if (boardList == null || boardList.isEmpty()) { %>
                    <p style="color:#64748b; font-size:13.5px;">등록된 문의나 리뷰가 없습니다.</p>
                <% } else {
                    for (String[] b : boardList) {
                        boolean isReply = b[3] != null && b[3].startsWith("[메이커 답변]");
                        boolean isInq = b[3] != null && b[3].startsWith("[문의");
                %>
                    <div style="padding:14px; border-bottom:1px solid #f1f5f9; background:<%= isReply ? "#f0fdfa" : "#fff" %>;">
                        <div style="display:flex; justify-content:space-between; font-size:12.5px; margin-bottom:6px;">
                            <div>
                                <span style="padding:2px 7px; border-radius:6px; font-size:11px; font-weight:800; margin-right:6px; background:<%= isReply ? "#0ca678" : (isInq ? "#e7f5ff" : "#fff3bf") %>; color:<%= isReply ? "#fff" : (isInq ? "#1971c2" : "#e67700") %>;">
                                    <%= isReply ? "메이커 답변" : (isInq ? "1:1 문의" : "★ " + b[5] + "점 리뷰") %>
                                </span>
                                <strong><%= b[1] %> (<%= b[2] %>)</strong>
                            </div>
                            <span style="color:#94a3b8;"><%= b[4] %></span>
                        </div>
                        <div style="font-size:14px; color:#1e293b; margin-bottom:8px;"><%= b[3] %></div>
                        <% if (!isReply) { %>
                            <form action="MakerManage.wa?id=<%= p.getId() %>" method="post" style="display:flex; gap:8px;">
                                <input type="hidden" name="mode" value="replyInquiry">
                                <input type="hidden" name="parent_id" value="<%= b[0] %>">
                                <input type="hidden" name="target_user" value="<%= b[1] %>">
                                <input type="text" name="reply_text" class="mk-input" style="margin:0; flex:1;" placeholder="<%= b[1] %>님에게 메이커 답변을 남겨보세요" required>
                                <button type="submit" style="padding:0 16px; background:#00c4c4; color:#fff; border:none; border-radius:8px; font-weight:800; cursor:pointer; white-space:nowrap;">답변 등록</button>
                            </form>
                        <% } %>
                    </div>
                <%  }
                   } %>
            </div>
        </section>

        <!-- [탭 5] 관리자 승인 (수정 · 취소 신청) -->
        <section class="mk-pane" id="pane-approval">
            <div class="mk-sec-title"><i class="fa-solid fa-file-signature" style="color:#8b5cf6;"></i> 관리자 승인 요청 (수정 · 취소)</div>

            <div class="mk-card" style="background:#f8fafc;">
                <h3>📌 현재 심사 / 승인 상태 기록</h3>
                <div style="font-size:13.5px; line-height:1.8;">
                    <div>• <strong>현재 상태:</strong> <%= st %></div>
                    <div>• <strong>최근 등록/신청 일시:</strong> <%= metaInfo != null ? metaInfo[1] : "-" %></div>
                    <div>• <strong>최근 신청/반려 사유 기록:</strong> <%= metaInfo != null ? metaInfo[0] : "-" %></div>
                </div>
            </div>

            <div style="display:grid; grid-template-columns:1.5fr 1fr; gap:18px;">
                <div class="mk-card" style="margin:0;">
                    <h3>✏️ 프로젝트 핵심 정보 수정 신청 (관리자 검토 필요)</h3>
                    <form action="MakerManage.wa?id=<%= p.getId() %>" method="post">
                        <input type="hidden" name="mode" value="requestEdit">
                        <label class="mk-label">프로젝트 제목</label>
                        <input type="text" name="edit_title" class="mk-input" value="<%= p.getTitle() %>" required>

                        <label class="mk-label">핵심 설명 (Core Message)</label>
                        <textarea name="edit_core_message" class="mk-textarea" rows="3" required><%= p.getCoreMessage() != null ? p.getCoreMessage() : "" %></textarea>

                        <input type="hidden" name="edit_thumbnail_url" value="<%= p.getThumbnailUrl() %>">

                        <div style="display:grid; grid-template-columns:1fr 1fr; gap:10px;">
                            <div>
                                <label class="mk-label">목표 금액 (원)</label>
                                <input type="number" name="edit_target_amount" class="mk-input" value="<%= p.getTargetAmount() %>" min="10000" required>
                            </div>
                            <div>
                                <label class="mk-label">남은 마감일 (일)</label>
                                <input type="number" name="edit_remaining_day" class="mk-input" value="<%= p.getRemainingDay() %>" min="0" required>
                            </div>
                        </div>

                        <label class="mk-label">수정 신청 사유 (관리자 검토용)</label>
                        <input type="text" name="edit_reason" class="mk-input" placeholder="예: 목표 금액 조정 및 마감일 연장 요청" required>

                        <button type="submit" class="mk-btn-primary">관리자에게 수정 신청하기</button>
                    </form>
                </div>

                <div class="mk-card" style="margin:0; border-color:#ffc9c9; background:#fff5f5; display:flex; flex-direction:column; justify-content:space-between;">
                    <div>
                        <h3 style="color:#e03131;">🚫 프로젝트 취소 신청</h3>
                        <p style="font-size:12.5px; color:#868e96; margin-bottom:14px; line-height:1.6;">
                            프로젝트 취소는 관리자 승인 후 최종 반영되며, 기존 서포터 결제 내역은 환불 절차로 이관됩니다.
                        </p>
                        <form action="MakerManage.wa?id=<%= p.getId() %>" method="post" onsubmit="return confirm('정말 이 프로젝트의 취소를 신청하시겠습니까?');">
                            <input type="hidden" name="mode" value="requestCancel">
                            <label class="mk-label">취소 사유 *</label>
                            <textarea name="cancel_reason" class="mk-textarea" rows="4" placeholder="관리자에게 전달할 취소 사유를 구체적으로 입력해 주세요." required></textarea>
                            <button type="submit" class="mk-btn-danger">관리자에게 취소 신청하기</button>
                        </form>
                    </div>
                </div>
            </div>
        </section>

        <!-- [탭 6] 열람 횟수 및 각종 로그 기록 -->
        <section class="mk-pane" id="pane-logs">
            <div class="mk-sec-title"><i class="fa-solid fa-server" style="color:#0ea5e9;"></i> 내 상품 열람 횟수 및 로그 기록</div>
            <div class="mk-kpi-grid" style="grid-template-columns:repeat(3, 1fr);">
                <div class="mk-kpi-card">
                    <div class="mk-kpi-label">상세 페이지 누적 열람 횟수</div>
                    <div class="mk-kpi-val" style="color:#0ea5e9;"><%= nf.format(viewCount) %>회</div>
                    <div class="mk-kpi-sub">wadiz_view_log 실시간 집계</div>
                </div>
                <div class="mk-kpi-card">
                    <div class="mk-kpi-label">조회 대비 구매 전환율</div>
                    <div class="mk-kpi-val" style="color:#0ca678;"><%= conversionRate %>%</div>
                    <div class="mk-kpi-sub">유효 주문 <%= validOrderCount %>건 / 열람 <%= viewCount %>회</div>
                </div>
                <div class="mk-kpi-card">
                    <div class="mk-kpi-label">문의 · 리뷰 활동 로그</div>
                    <div class="mk-kpi-val"><%= boardList != null ? boardList.size() : 0 %>건</div>
                    <div class="mk-kpi-sub">누적 서포터 소통 기록</div>
                </div>
            </div>

            <div class="mk-card">
                <h3>🕒 최근 상품 열람(방문) 타임스탬프 로그 (최신 20건)</h3>
                <% if (viewLogs == null || viewLogs.isEmpty()) { %>
                    <p style="color:#64748b; font-size:13.5px;">아직 기록된 열람 로그가 없습니다. 상세 페이지에 방문하면 자동으로 기록됩니다.</p>
                <% } else { %>
                    <table class="mk-table">
                        <tr><th>No.</th><th>이벤트 유형</th><th>열람 일시</th></tr>
                        <% for (int i = 0; i < viewLogs.size(); i++) { %>
                            <tr>
                                <td><%= i + 1 %></td>
                                <td><span style="color:#0ea5e9; font-weight:800;">PAGE_VIEW</span> · 상세페이지 열람</td>
                                <td><%= viewLogs.get(i) %></td>
                            </tr>
                        <% } %>
                    </table>
                <% } %>
            </div>
        </section>
    </main>
</div>

<script>
function switchMakerTab(tabName) {
    if (tabName === 'payments' && !document.getElementById('pane-payments')) {
        window.location.assign('MakerManage.wa?id=<%= p.getId() %>&tab=payments');
        return;
    }
    document.querySelectorAll('.mk-nav-btn').forEach(b => b.classList.remove('active'));
    document.querySelectorAll('.mk-pane').forEach(p => p.classList.remove('active'));
    const btn = document.getElementById('nav-' + tabName);
    const pane = document.getElementById('pane-' + tabName);
    if (btn && pane) {
        btn.classList.add('active');
        pane.classList.add('active');
        const url = new URL(window.location.href);
        url.searchParams.set('tab', tabName);
        history.replaceState(null, '', url.toString());
        sessionStorage.setItem('sml_maker_tab_<%= p.getId() %>', tabName);
    }
}

window.addEventListener('DOMContentLoaded', () => {
    const urlTab = new URLSearchParams(window.location.search).get('tab');
    const savedTab = sessionStorage.getItem('sml_maker_tab_<%= p.getId() %>');
    const targetTab = urlTab || savedTab || '<%= initTab %>';
    switchMakerTab(targetTab);
});

function filterCustomers() {
    const statusVal = document.getElementById('custStatusFilter').value;
    const kw = document.getElementById('custSearchInput').value.toLowerCase().trim();
    const rows = document.querySelectorAll('#customerTable tbody tr.cust-row');
    let visible = 0;
    rows.forEach(tr => {
        const st = tr.getAttribute('data-status');
        const text = tr.innerText.toLowerCase();
        const matchSt = (statusVal === 'ALL' || st === statusVal);
        const matchKw = (!kw || text.includes(kw));
        if (matchSt && matchKw) {
            tr.style.display = '';
            visible++;
        } else {
            tr.style.display = 'none';
        }
    });
    document.getElementById('custVisibleCnt').textContent = visible;
}

function copyText(txt) {
    navigator.clipboard.writeText(txt).then(() => alert('배송지 주소가 복사되었습니다.'));
}

function exportCustomersCSV() {
    const rows = document.querySelectorAll('#customerTable tr');
    let csv = '\uFEFF';
    rows.forEach(tr => {
        if (tr.style.display === 'none') return;
        const cols = Array.from(tr.querySelectorAll('th, td')).map(td => {
            const sel = td.querySelector('select');
            const val = sel ? sel.options[sel.selectedIndex].text : td.innerText;
            return '"' + val.replace(/복사/g, '').replace(/\n/g, ' ').replace(/"/g, '""').trim() + '"';
        });
        csv += cols.join(',') + '\n';
    });
    const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
    const link = document.createElement('a');
    link.href = URL.createObjectURL(blob);
    link.download = 'SML_고객배송목록_#<%= p.getId() %>.csv';
    link.click();
}
</script>
</body>
</html>