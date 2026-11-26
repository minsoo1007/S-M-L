package wadiz.order.action;

import java.util.Map;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.order.dao.OrderDAO;
import wadiz.order.payment.FundingWeb;
import wadiz.maker.dao.MakerRefundDAO;

public class WadizOrderDetailAction implements Action {
    @Override
    public ActionForward execute(HttpServletRequest request, HttpServletResponse response) throws Exception {
        request.setCharacterEncoding("UTF-8");

        int orderId;
        try {
            orderId = Integer.parseInt(request.getParameter("order_id"));
        } catch (NumberFormatException e) {
            response.sendError(400);
            return null;
        }
        String buyer = FundingWeb.user(request.getSession(false));
        if (buyer == null) {
            response.sendError(403);
            return null;
        }
        ActionForward forward = new ActionForward();
        if ("POST".equals(request.getMethod()) && "requestRefund".equals(request.getParameter("mode"))) {
            if (!FundingWeb.validCsrf(request)) {
                response.sendError(403);
                return null;
            }
            String category = request.getParameter("category");
            String reasonCode = request.getParameter("reason_code");
            String detail = request.getParameter("reason");
            boolean changeOfMind = "CHANGE_OF_MIND".equals(category);
            if ((!changeOfMind && !"SELLER_FAULT".equals(category))
                    || reasonCode == null || reasonCode.isBlank()) {
                response.sendError(400);
                return null;
            }
            boolean detailRequired = !changeOfMind || "기타 (직접 입력)".equals(reasonCode.trim());
            if (detailRequired && (detail == null || detail.isBlank())) {
                response.sendError(400);
                return null;
            }
            String composed = FundingWeb.composeReason(reasonCode, detail);
            if (composed.isBlank() || composed.length() > 1000) {
                response.sendError(400);
                return null;
            }
            boolean created = new MakerRefundDAO().request(orderId, buyer, changeOfMind, composed);
            if (!created) {
                java.util.Map<String, String> existing = new OrderDAO().getOrderDetail(orderId);
                if (existing == null || !buyer.equals(existing.get("userId"))) {
                    response.sendError(403);
                    return null;
                }
                if (!"PENDING".equals(existing.get("refundStatus"))) {
                    response.sendError(409, "주문 상태가 변경되어 환불을 신청할 수 없습니다.");
                    return null;
                }
            }
            forward.setRedirect(true);
            forward.setPath("./OrderDetail.wa?order_id=" + orderId);
            return forward;
        }
        
        Map<String,String> orderDetail = new OrderDAO().getOrderDetail(orderId);
        if (orderDetail == null) { response.sendError(404); return null; }
        if (!buyer.equals(orderDetail.get("userId"))) { response.sendError(403); return null; }
        request.setAttribute("orderDetail", orderDetail);
        forward.setRedirect(false);
        boolean useReceiptView = "true".equals(orderDetail.get("reservedV2"))
                || "REFUNDED".equals(orderDetail.get("paymentStatus"));
        forward.setPath(useReceiptView ?"./wadiz_reserved_detail.jsp":"./wadiz_order_detail.jsp");
        return forward;
    }
}
