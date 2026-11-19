package wadiz.order.action;

import java.util.Map;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.order.dao.OrderDAO;

public class WadizOrderDetailAction implements Action {
    @Override
    public ActionForward execute(HttpServletRequest request, HttpServletResponse response) throws Exception {
        request.setCharacterEncoding("UTF-8");

        int orderId = request.getParameter("order_id") != null ? Integer.parseInt(request.getParameter("order_id")) : 1;
        OrderDAO orderDao = new OrderDAO();
        Map<String, String> orderDetail = orderDao.getOrderDetail(orderId);

        if(orderDetail==null){response.sendError(404);return null;}
        if(!orderDetail.get("userId").equals(wadiz.order.payment.FundingWeb.user(request.getSession(false)))){response.sendError(403);return null;}
        request.setAttribute("orderDetail", orderDetail);

        ActionForward forward = new ActionForward();
        forward.setRedirect(false);
        forward.setPath("true".equals(orderDetail.get("reservedV2"))?"./wadiz_reserved_detail.jsp":"./wadiz_order_detail.jsp");
        return forward;
    }
}
