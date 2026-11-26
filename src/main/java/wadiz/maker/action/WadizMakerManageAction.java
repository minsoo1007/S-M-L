package wadiz.maker.action;

import java.util.*;
import javax.servlet.http.*;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.maker.dao.MakerManageDAO;
import wadiz.product.dto.ProductDTO;

public class WadizMakerManageAction implements Action {
    @Override
    public ActionForward execute(HttpServletRequest request, HttpServletResponse response) throws Exception {
        ActionForward forward = new ActionForward();
        HttpSession session = request.getSession();

        String userId = (String) session.getAttribute("user_id");
        String userName = (String) session.getAttribute("user_name");
        @SuppressWarnings("unchecked")
        Map<String, String> loginUser = (Map<String, String>) session.getAttribute("loginUser");
        if (loginUser != null) {
            if (userId == null) userId = loginUser.get("userId") != null ? loginUser.get("userId") : loginUser.get("id");
            if (userName == null) userName = loginUser.get("name");
        }

        if (userId == null || userId.trim().isEmpty()) {
            forward.setRedirect(true);
            forward.setPath("./Login.wa");
            return forward;
        }

        int productId = 0;
        try { productId = Integer.parseInt(request.getParameter("id")); } catch (Exception e) {}

        MakerManageDAO dao = new MakerManageDAO();
        if (productId <= 0 || !dao.isProjectOwner(productId, userId, userName)) {
            forward.setRedirect(true);
            forward.setPath("./MyPage.wa?tab=projects");
            return forward;
        }

        if ("payments".equals(request.getParameter("tab"))) {
            wadiz.maker.dao.MakerRefundDAO refunds = new wadiz.maker.dao.MakerRefundDAO();
            String token = (String) session.getAttribute("refundToken");
            if ("POST".equals(request.getMethod())) {
                if (token == null || !token.equals(request.getParameter("token"))) {
                    response.sendError(403);
                    return null;
                }
                String actionMode = request.getParameter("actionMode");
                if ("makerRefund".equals(actionMode)) {
                    int orderId;
                    try { orderId = Integer.parseInt(request.getParameter("orderId")); }
                    catch (NumberFormatException e) { response.sendError(400); return null; }
                    String reasonCategory = request.getParameter("reasonCategory");
                    String reasonDetail = request.getParameter("reasonDetail");
                    if (reasonCategory == null || reasonCategory.isBlank()
                            || reasonDetail == null || reasonDetail.isBlank()
                            || reasonDetail.length() > 900) {
                        response.sendError(400);
                        return null;
                    }
                    String composed = wadiz.order.payment.FundingWeb.composeReason(reasonCategory, reasonDetail);
                    if (!refunds.makerDirectRefund(productId, orderId, userId, composed)) {
                        response.sendError(409);
                        return null;
                    }
                } else {
                    int refundId;
                    try { refundId = Integer.parseInt(request.getParameter("refundId")); }
                    catch (NumberFormatException e) { response.sendError(400); return null; }
                    if (!refunds.approve(productId, refundId, userId, request.getParameter("category"))) {
                        response.sendError(409);
                        return null;
                    }
                }
                forward.setRedirect(true);
                forward.setPath("./MakerManage.wa?id=" + productId + "&tab=payments");
                return forward;
            } else {
                if (token == null) session.setAttribute("refundToken", UUID.randomUUID().toString());
                request.setAttribute("projectId", productId);
                request.setAttribute("paymentRows", refunds.list(productId, userId));
            }
        }
        
        String mode = request.getParameter("mode");
        if ("POST".equalsIgnoreCase(request.getMethod()) && mode != null) {
            if ("updateImage".equals(mode)) {
                String newThumb = request.getParameter("thumbnail_url");
                if (newThumb != null && !newThumb.trim().isEmpty()) {
                    dao.updateThumbnail(productId, newThumb.trim());
                }
                forward.setRedirect(true);
                forward.setPath("./MakerManage.wa?id=" + productId + "&tab=update&msg=imgSaved");
                return forward;
            } else if ("saveStory".equals(mode)) {
                String storyContent = request.getParameter("story_content");
                if (storyContent != null && !storyContent.trim().isEmpty()) {
                    dao.saveCustomStory(productId, storyContent.trim());
                }
                forward.setRedirect(true);
                forward.setPath("./MakerManage.wa?id=" + productId + "&tab=update&msg=storySaved");
                return forward;
            } else if ("addNews".equals(mode)) {
                String newsCat = request.getParameter("news_category");
                String newsTitle = request.getParameter("news_title");
                String newsContent = request.getParameter("news_content");
                if (newsTitle != null && !newsTitle.trim().isEmpty()) {
                    dao.addProjectNews(productId, newsCat, newsTitle.trim(), newsContent.trim());
                }
                forward.setRedirect(true);
                forward.setPath("./MakerManage.wa?id=" + productId + "&tab=update&msg=newsAdded");
                return forward;
            } else if ("deleteNews".equals(mode)) {
                int newsId = Integer.parseInt(request.getParameter("news_id"));
                dao.deleteProjectNews(productId, newsId);
                forward.setRedirect(true);
                forward.setPath("./MakerManage.wa?id=" + productId + "&tab=update&msg=newsDeleted");
                return forward;
            } else if ("requestEdit".equals(mode)) {
                String title = request.getParameter("edit_title");
                String core = request.getParameter("edit_core_message");
                String thumb = request.getParameter("edit_thumbnail_url");
                long targetAmt = Long.parseLong(request.getParameter("edit_target_amount"));
                int remDay = Integer.parseInt(request.getParameter("edit_remaining_day"));
                String reason = request.getParameter("edit_reason");
                dao.submitEditRequest(productId, title, core, thumb, targetAmt, remDay, reason);
                forward.setRedirect(true);
                forward.setPath("./MakerManage.wa?id=" + productId + "&tab=approval&msg=editReq");
                return forward;
            } else if ("requestCancel".equals(mode)) {
                String reason = request.getParameter("cancel_reason");
                dao.submitCancelRequest(productId, reason);
                forward.setRedirect(true);
                forward.setPath("./MakerManage.wa?id=" + productId + "&tab=approval&msg=cancelReq");
                return forward;
            } else if ("replyInquiry".equals(mode)) {
                String parentId = request.getParameter("parent_id");
                String targetUser = request.getParameter("target_user");
                String replyText = request.getParameter("reply_text");
                if (replyText != null && !replyText.trim().isEmpty()) {
                    dao.addMakerReply(productId, userId, userName != null ? userName : userId, parentId, targetUser, replyText.trim());
                }
                forward.setRedirect(true);
                forward.setPath("./MakerManage.wa?id=" + productId + "&tab=board&msg=replyDone");
                return forward;
            } else if ("updateShipStatus".equals(mode)) {
                int orderId = Integer.parseInt(request.getParameter("order_id"));
                String shipStatus = request.getParameter("ship_status");
                dao.updateOrderShippingStatus(orderId, shipStatus, productId);
                forward.setRedirect(true);
                forward.setPath("./MakerManage.wa?id=" + productId + "&tab=customers&msg=shipSaved");
                return forward;
            }
        }

        ProductDTO project = dao.getMyProjectDetail(productId);
        List<String[]> customers = dao.getOrderCustomers(productId);
        List<String[]> quantities = dao.getProductionQuantities(productId);
        List<String[]> boardList = dao.getAllCommentsAndReviews(productId);
        String[] metaInfo = dao.getProjectMetaInfo(productId);
        int viewCount = dao.getProductViewCount(productId);
        List<String> viewLogs = dao.getRecentViewLogs(productId);

        long validOrderAmount = 0;
        int validOrderCount = 0;
        int totalProdQty = 0;
        for (String[] c : customers) {
            String st = c[9];
            if (!"CANCEL".equalsIgnoreCase(st) && !"CANCELED".equalsIgnoreCase(st) && !"FAIL".equalsIgnoreCase(st)) {
                validOrderAmount += Long.parseLong(c[4]);
                totalProdQty += Integer.parseInt(c[3]);
                validOrderCount++;
            }
        }

        long grossFunding = validOrderAmount > 0 ? validOrderAmount : project.getTotalAmount();
        long platformFee = Math.round(grossFunding * 0.20); // 플랫폼 20%
        long sellerPayout = grossFunding - platformFee;     // 판매자 순수익 80%

        // 펀딩 종료일 예상 수익 계산 (30일 기준 경과일 대비 일평균 추세 반영)
        int remDay = Math.max(0, project.getRemainingDay());
        int elapsedDays = Math.max(1, 30 - Math.min(29, remDay));
        long dailyAvg = grossFunding / elapsedDays;
        long projectedGross = grossFunding + (dailyAvg * remDay);
        long projectedNet = Math.round(projectedGross * 0.80);

        double conversionRate = viewCount > 0 ? Math.round((validOrderCount * 10000.0) / viewCount) / 100.0 : 0.0;

        request.setAttribute("project", project);
        request.setAttribute("customers", customers);
        request.setAttribute("quantities", quantities);
        request.setAttribute("boardList", boardList);
        request.setAttribute("metaInfo", metaInfo);
        request.setAttribute("viewCount", viewCount);
        request.setAttribute("viewLogs", viewLogs);
        request.setAttribute("grossFunding", grossFunding);
        request.setAttribute("platformFee", platformFee);
        request.setAttribute("sellerPayout", sellerPayout);
        request.setAttribute("projectedGross", projectedGross);
        request.setAttribute("projectedNet", projectedNet);
        request.setAttribute("totalProdQty", totalProdQty);
        request.setAttribute("validOrderCount", validOrderCount);
        request.setAttribute("conversionRate", conversionRate);
        request.setAttribute("customStory", dao.getCustomStory(productId));
        request.setAttribute("newsList", dao.getProjectNews(productId));

        forward.setRedirect(false);
        forward.setPath("./wadiz_maker_manage.jsp");
        return forward;
    }
}
