package wadiz.admin.action;

import java.util.LinkedHashSet;
import java.util.Set;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import wadiz.admin.dao.AdminAutoPilotDAO;
import wadiz.admin.dao.AdminDAO;
import wadiz.admin.dao.AdminSettlementApprovalDAO;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.order.payment.FundingWeb;

public class WadizAdminStatusAction implements Action {
    @Override
    public ActionForward execute(HttpServletRequest request, HttpServletResponse response) throws Exception {
        request.setCharacterEncoding("UTF-8");
        
        HttpSession authSession = request.getSession(false);
        String authUser = FundingWeb.user(authSession);
        boolean isAdmin = authUser != null && ("admin".equalsIgnoreCase(authUser)
                || "ADMIN".equalsIgnoreCase(String.valueOf(authSession.getAttribute("role"))));
        if (!isAdmin) {
            response.sendError(authUser == null ? HttpServletResponse.SC_UNAUTHORIZED : HttpServletResponse.SC_FORBIDDEN);
            return null;
        }

        AdminDAO adminDao = new AdminDAO();
        AdminAutoPilotDAO autoDao = new AdminAutoPilotDAO();

        String adminId = resolveAdminId(request);
        String cmd = request.getParameter("cmd");
        String actionType = request.getParameter("action");
        String filter = request.getParameter("filter") != null ? request.getParameter("filter") : "ALL";
        String tab = request.getParameter("tab") != null ? request.getParameter("tab") : "dashboard";
        String sub = request.getParameter("sub") != null ? request.getParameter("sub") : "";

        // 기존 호환: cmd 없이 action만 들어온 경우 처리
        if (cmd == null || cmd.isEmpty()) {
            cmd = ("DELETE".equals(actionType)) ? "PROJECT_DELETE" : "PROJECT_STATUS";
        }

        String toastMsg = "요청하신 작업이 정상적으로 처리되었습니다.";

        switch (cmd) {
            // =================================================================
            // [AI · 오토파일럿 자동화 제어]
            // =================================================================
        
        case "SAVE_ALERT_EMAIL": {
            String alertEmail = request.getParameter("alertEmail");
            autoDao.saveAutoConfig("ALERT_EMAIL", alertEmail, adminId);
            toastMsg = "알림 수신 이메일 주소가 저장되었습니다.";
            break;
        }
        case "TEST_ALERT_EMAIL": {
            boolean sent = autoDao.sendEmailNotification(
                "✅ [S-M-L 관리자 알림] 이메일 연동 테스트 성공!",
                "S-M-L AI 관제센터 이메일 알림이 정상적으로 연동되었습니다.\n앞으로 환불 동반 취소, 이상 거래(FDS), 저평점 리뷰 발생 시 이곳으로 즉시 보고됩니다."
            );
            toastMsg = sent
                ? "테스트 메일을 발송했습니다! 수신함을 확인해 보세요."
                : "메일 발송에 실패했습니다. 수신 이메일 주소와 발신용 앱 비밀번호 설정을 확인해 주세요.";
            break;
        }
        
        case "UNDO_AI_PROJECT": {
            int productId = parseIntSafe(request.getParameter("productId"), 0);
            String undoStatus = request.getParameter("undoStatus");
            if (undoStatus == null || undoStatus.isEmpty()) undoStatus = "PENDING";
            if (productId > 0) {
                adminDao.updateProjectStatusWithReason(productId, undoStatus, "관리자 1클릭 원복 처리", adminId);
                toastMsg = "프로젝트 #" + productId + "의 AI 처리가 취소되어 [" + undoStatus + "] 상태로 원복되었습니다.";
            }
            break;
        }
        case "AUTO_APPROVE_EDIT": {
            int cnt = autoDao.autoApproveSafeEditRequests(adminId);
            toastMsg = "AI 검증 통과 판매자 수정 신청 " + cnt + "건을 일괄 승인했습니다.";
            break;
        }
        case "EDIT_APPROVE": {
            int productId = parseIntSafe(request.getParameter("productId"), 0);
            if (productId > 0) {
                int refCnt = adminDao.approveEditRequest(productId, adminId);
                toastMsg = "프로젝트 #" + productId + "의 수정 권한이 승인되었습니다. (판매자 알림 발송"
                         + (refCnt > 0 ? " · 기존 결제/예약 " + refCnt + "건 자동 환불 및 구매자 알림 완료)" : ")");
            }
            break;
        }
        case "EDIT_REJECT": {
            int productId = parseIntSafe(request.getParameter("productId"), 0);
            String reason = request.getParameter("rejectReason");
            if (productId > 0) {
                adminDao.rejectEditRequest(productId, reason, adminId);
                toastMsg = "프로젝트 #" + productId + "의 수정 신청이 반려되어 기존 승인 상태가 유지됩니다.";
            }
            break;
        }
        case "CANCEL_APPROVE": {
            int productId = parseIntSafe(request.getParameter("productId"), 0);
            if (productId > 0) {
                int refCnt = adminDao.approveCancelRequest(productId, adminId);
                toastMsg = "프로젝트 #" + productId + "의 취소가 승인되어 DB 기록이 보존되었습니다."
                         + (refCnt > 0 ? " (기존 결제/예약 " + refCnt + "건 자동 환불 및 구매자 알림 완료)" : "");
            }
            break;
        }
        case "CANCEL_REJECT": {
            int productId = parseIntSafe(request.getParameter("productId"), 0);
            String reason = request.getParameter("rejectReason");
            if (productId > 0) {
                adminDao.rejectCancelRequest(productId, reason, adminId);
                toastMsg = "프로젝트 #" + productId + "의 취소 신청이 반려되어 기존 승인 상태가 유지됩니다.";
            }
            break;
        }
        
        
        case "RUN_AUTOPILOT_ALL": {
                toastMsg = autoDao.runFullAutoPilot(adminId);
                break;
            }
            case "TOGGLE_AUTO": {
                String key = request.getParameter("configKey");
                String val = request.getParameter("configVal");
                autoDao.saveAutoConfig(key, val, adminId);
                toastMsg = "자동화 설정이 [" + val + "] 상태로 저장되었습니다.";
                break;
            }
            case "SAVE_API_KEY": {
                String apiKey = request.getParameter("apiKey");
                autoDao.saveAutoConfig("GEMINI_API_KEY", apiKey, adminId);
                toastMsg = (apiKey != null && !apiKey.trim().isEmpty())
                    ? "Gemini AI API 키가 저장되었습니다. 이제 생성형 AI 모드로 동작합니다."
                    : "API 키가 해제되어 자체 AI 엔진 모드로 전환되었습니다.";
                break;
            }
            case "AUTO_APPROVE_SAFE": {
                int cnt = autoDao.autoApproveSafeProjects(adminId);
                toastMsg = "AI 검증 통과(85점 이상) 프로젝트 " + cnt + "건을 일괄 승인했습니다.";
                break;
            }
            case "AUTO_SETTLE_ALL": {
                int cnt = autoDao.autoSettleClosedProjects(adminId);
                toastMsg = "마감·달성 완료 프로젝트 " + cnt + "건의 정산(80%)을 일괄 승인했습니다.";
                break;
            }
            case "AUTO_REFUND_ALL": {
                int cnt = autoDao.autoRefundFailedProjects(adminId);
                toastMsg = "목표 미달성 마감 프로젝트 " + cnt + "건을 일괄 환불 처리했습니다.";
                break;
            }
            case "AUTO_VIP_REWARD": {
                int cnt = autoDao.autoRewardVipUsers(adminId);
                toastMsg = "우수 VIP 서포터 " + cnt + "명에게 감사 포인트(3,000P)와 쿠폰 1장을 지급했습니다.";
                break;
            }
            case "AUTO_CS_ANSWER_ALL": {
                int cnt = autoDao.autoAnswerAllWaitingQna(adminId);
                toastMsg = "답변 대기 중인 1:1 문의 " + cnt + "건에 AI 답변을 일괄 등록했습니다.";
                break;
            }

            // =================================================================
            // [2. 프로젝트 심사 제어]
            // =================================================================
            case "PROJECT_STATUS": {
                int productId = parseIntSafe(request.getParameter("productId"), 0);
                String rejectReason = request.getParameter("rejectReason");
                if (productId > 0 && actionType != null) {
                    adminDao.updateProjectStatusWithReason(productId, actionType, rejectReason, adminId);
                    toastMsg = "프로젝트 #" + productId + " 상태가 [" + actionType + "] 처리되었습니다.";
                }
                break;
            }
            case "PROJECT_STEP": {
                int productId = parseIntSafe(request.getParameter("productId"), 0);
                String prodStep = request.getParameter("prodStep");
                if (productId > 0 && prodStep != null) {
                    adminDao.updateProjectStep(productId, prodStep, adminId);
                    toastMsg = "프로젝트 #" + productId + " 제작 공정이 [" + prodStep + "] 단계로 변경되었습니다.";
                }
                break;
            }
            case "PROJECT_DELETE": {
                int productId = parseIntSafe(request.getParameter("productId"), 0);
                if (productId > 0) {
                    adminDao.deleteProject(productId, adminId);
                    toastMsg = "프로젝트 #" + productId + "가 영구 삭제되었습니다.";
                }
                break;
            }

            // =================================================================
            // [3. 정산 관리 제어]
            // =================================================================
            case "SETTLE_APPROVE":
            case "SETTLE_APPROVE_SELECTED": {
                HttpSession approvalSession = request.getSession(false);
                String approver = FundingWeb.user(approvalSession);
                if (approver == null || !"admin".equalsIgnoreCase(String.valueOf(approvalSession.getAttribute("role")))) {
                    response.sendError(HttpServletResponse.SC_FORBIDDEN);
                    return null;
                }
                if (!"POST".equalsIgnoreCase(request.getMethod())) {
                    response.sendError(HttpServletResponse.SC_METHOD_NOT_ALLOWED);
                    return null;
                }
                if (!FundingWeb.validCsrf(request)) {
                    response.sendError(HttpServletResponse.SC_FORBIDDEN);
                    return null;
                }
                String[] values = request.getParameterValues("productId");
                int limit = "SETTLE_APPROVE".equals(cmd) ? 1 : AdminSettlementApprovalDAO.MAX_SELECTION;
                if (values == null || values.length == 0 || values.length > limit) {
                    response.sendError(HttpServletResponse.SC_BAD_REQUEST);
                    return null;
                }
                Set<Integer> ids = new LinkedHashSet<>();
                for (String value : values) {
                    int id = parseIntSafe(value, 0);
                    if (id <= 0) {
                        response.sendError(HttpServletResponse.SC_BAD_REQUEST);
                        return null;
                    }
                    ids.add(id);
                }
                AdminSettlementApprovalDAO.Result result = new AdminSettlementApprovalDAO().approve(ids, approver);
                toastMsg = "정산 승인 " + result.approved + "건"
                        + " · 조건 미충족/기처리 " + result.skipped + "건"
                        + " · 처리 실패 " + result.failed + "건";
                tab = "finance";
                sub = "fin-1";
                break;
            }
            case "BULK_REFUND": {
                int productId = parseIntSafe(request.getParameter("productId"), 0);
                if (productId > 0) {
                    int cnt = adminDao.bulkRefundUnfundedProject(productId, adminId);
                    toastMsg = "프로젝트 #" + productId + " 서포터 주문 " + cnt + "건이 일괄 환불 처리되었습니다.";
                }
                break;
            }

            // =================================================================
            // [4. 주문 및 결제 관제]
            // =================================================================
            case "ORDER_STATUS": {
                int orderId = parseIntSafe(request.getParameter("orderId"), 0);
                String payStatus = request.getParameter("payStatus");
                String reasonCategory = request.getParameter("reasonCategory");
                String reasonDetail = request.getParameter("reason");
                String composedReason = FundingWeb.composeReason(reasonCategory, reasonDetail);
                if (orderId > 0 && payStatus != null) {
                    adminDao.updateOrderPaymentStatus(orderId, payStatus, composedReason, adminId);
                    toastMsg = "주문 #" + orderId + " 결제 상태가 [" + payStatus + "] 변경되었습니다.";
                }
                break;
            }

            // =================================================================
            // [5. 회원 및 메이커 CRM]
            // =================================================================
            case "USER_BENEFIT": {
                String userId = request.getParameter("userId");
                int addPoint = parseIntSafe(request.getParameter("addPoint"), 0);
                int addCoupon = parseIntSafe(request.getParameter("addCoupon"), 0);
                if (userId != null && !userId.isEmpty()) {
                    adminDao.grantUserBenefit(userId, addPoint, addCoupon, adminId);
                    toastMsg = "회원 [" + userId + "]님에게 포인트 +" + addPoint + "P / 쿠폰 +" + addCoupon + "장을 지급했습니다.";
                }
                break;
            }
            case "USER_STATUS": {
                String userId = request.getParameter("userId");
                String userStatus = request.getParameter("userStatus");
                if (userId != null && !userId.isEmpty() && userStatus != null) {
                    boolean updated = adminDao.updateUserStatus(userId, userStatus, adminId);
                    toastMsg = updated ? "회원 [" + userId + "] 계정 상태가 [" + userStatus + "] 변경되었습니다."
                            : "계정 상태를 변경하지 못했습니다. 회원과 현재 상태를 확인해 주세요.";
                }
                break;
            }

            // =================================================================
            // [6. CS 커뮤니티]
            // =================================================================
            case "QNA_ANSWER": {
                int qnaId = parseIntSafe(request.getParameter("qnaId"), 0);
                String answer = request.getParameter("answer");
                if (qnaId > 0 && answer != null && !answer.trim().isEmpty()) {
                    adminDao.answerQna(qnaId, answer.trim(), adminId);
                    toastMsg = "1:1 문의 #" + qnaId + " 답변이 등록되었습니다.";
                }
                break;
            }
            case "REPORT_ANSWER": {
                int reportId = parseIntSafe(request.getParameter("reportId"), 0);
                String answer = request.getParameter("answer");
                if (reportId > 0 && answer != null && !answer.trim().isEmpty()) {
                    adminDao.answerReport(reportId, answer.trim(), adminId);
                    toastMsg = "신고 #" + reportId + " 답변이 등록되었습니다.";
                }
                
                break;
            }
            case "COMMENT_DELETE": {
                int commentId = parseIntSafe(request.getParameter("commentId"), 0);
                if (commentId > 0) {
                    adminDao.deleteComment(commentId, adminId);
                    toastMsg = "부적절 리뷰 #" + commentId + "가 삭제되었습니다.";
                }
                break;
            }
            case "NOTICE_ADD": {
                String noticeType = request.getParameter("noticeType");
                String title = request.getParameter("title");
                String content = request.getParameter("content");
                int isPinned = "1".equals(request.getParameter("isPinned")) ? 1 : 0;
                if (title != null && !title.trim().isEmpty()) {
                    adminDao.addNotice(noticeType != null ? noticeType : "NOTICE", title.trim(), content != null ? content.trim() : "", isPinned, adminId);
                    toastMsg = "공지/FAQ가 등록되었습니다.";
                }
                break;
            }
            case "NOTICE_DELETE": {
                int noticeId = parseIntSafe(request.getParameter("noticeId"), 0);
                if (noticeId > 0) {
                    adminDao.deleteNotice(noticeId, adminId);
                    toastMsg = "공지/FAQ #" + noticeId + "가 삭제되었습니다.";
                }
                break;
            }

            // =================================================================
            // [7. 스토어 전시]
            // =================================================================
            case "BANNER_ADD": {
                String title = request.getParameter("title");
                String subtitle = request.getParameter("subtitle");
                String imageUrl = request.getParameter("imageUrl");
                String linkUrl = request.getParameter("linkUrl");
                int displayOrder = parseIntSafe(request.getParameter("displayOrder"), 1);
                if (title != null && !title.trim().isEmpty()) {
                    adminDao.addBanner(title.trim(), subtitle != null ? subtitle.trim() : "",
                        imageUrl != null ? imageUrl.trim() : "", linkUrl != null ? linkUrl.trim() : "./Main.wa",
                        displayOrder, adminId);
                    toastMsg = "새 히어로 배너가 등록되었습니다.";
                }
                break;
            }
            case "BANNER_TOGGLE": {
                int bannerId = parseIntSafe(request.getParameter("bannerId"), 0);
                int isActive = parseIntSafe(request.getParameter("isActive"), 1);
                if (bannerId > 0) {
                    adminDao.toggleBannerStatus(bannerId, isActive, adminId);
                    toastMsg = "배너 #" + bannerId + " 노출 상태가 변경되었습니다.";
                }
                break;
            }
            case "BANNER_DELETE": {
                int bannerId = parseIntSafe(request.getParameter("bannerId"), 0);
                if (bannerId > 0) {
                    adminDao.deleteBanner(bannerId, adminId);
                    toastMsg = "배너 #" + bannerId + "가 삭제되었습니다.";
                }
                break;
            }
            case "CATEGORY_UPDATE": {
                int productId = parseIntSafe(request.getParameter("productId"), 0);
                String newCategory = request.getParameter("newCategory");
                if (productId > 0 && newCategory != null && !newCategory.isEmpty()) {
                    adminDao.updateProductCategory(productId, newCategory, adminId);
                    toastMsg = "프로젝트 #" + productId + " 카테고리가 [" + newCategory + "]로 변경되었습니다.";
                }
                break;
            }
            case "PUSH_SEND": {
                String targetGroup = request.getParameter("targetGroup");
                String title = request.getParameter("title");
                String message = request.getParameter("message");
                if (title != null && !title.trim().isEmpty()) {
                    adminDao.sendAdminPush(targetGroup != null ? targetGroup : "ALL", title.trim(), message != null ? message.trim() : "", adminId);
                    toastMsg = "알림 메시지가 발송 및 기록되었습니다.";
                }
                break;
            }
        }

        HttpSession session = request.getSession(true);
        session.setAttribute("adminToast", toastMsg);

        StringBuilder redirectUrl = new StringBuilder("./Admin.wa?tab=").append(tab).append("&filter=").append(filter);
        if (!sub.isEmpty()) {
            redirectUrl.append("&sub=").append(sub);
        }

        ActionForward forward = new ActionForward();
        forward.setRedirect(true);
        forward.setPath(redirectUrl.toString());
        return forward;
    }

    private String resolveAdminId(HttpServletRequest request) {
        String uid = FundingWeb.user(request.getSession(false));
        if (uid != null && !uid.trim().isEmpty()) {
            return uid.trim();
        }
        return "admin";
    }

    private int parseIntSafe(String s, int def) {
        try { return Integer.parseInt(s); } catch (Exception e) { return def; }
    }
}
