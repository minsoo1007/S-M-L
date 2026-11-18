package wadiz.order.action;

import java.util.List;
import java.util.Map;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.order.dao.OrderDAO;
import wadiz.cart.dao.CartDAO;

public class WadizOrderProcessAction implements Action {
    @Override
    public ActionForward execute(HttpServletRequest request, HttpServletResponse response) throws Exception {
        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession();

        Map<String, String> loginUser = (Map<String, String>) session.getAttribute("loginUser");
        String userId = (String) session.getAttribute("user_id");
        if (userId == null && loginUser != null) userId = loginUser.get("userId");
        if (userId == null) userId = "user1";

        String receiverName = request.getParameter("receiver_name");
        String receiverPhone = request.getParameter("receiver_phone");
        String address = request.getParameter("address");
        String paymentMethod = request.getParameter("payment_method");
        String paymentStatus = "FAIL".equals(request.getParameter("simulate_fail")) ? "FAIL" : "SUCCESS";
        String fromCart = request.getParameter("fromCart");

        OrderDAO orderDao = new OrderDAO();
        CartDAO cartDao = new CartDAO();
        int lastOrderId = 0;

        if ("1".equals(fromCart)) {
            List<String[]> cartList = cartDao.getCartList(userId);
            for (String[] item : cartList) {
                int prodId = Integer.parseInt(item[1]);
                String rName = item[2];
                int uPrice = Integer.parseInt(item[3]);
                int qty = Integer.parseInt(item[4]);
                lastOrderId = orderDao.createFullOrder(prodId, userId, rName, qty, (long) uPrice * qty,
                        receiverName, receiverPhone, address, paymentMethod, paymentStatus);
            }
            if ("SUCCESS".equals(paymentStatus)) {
                cartDao.clearCart(userId);
            }
        } else {
            int prodId = Integer.parseInt(request.getParameter("product_id"));
            String rName = request.getParameter("reward_name");
            int qty = Integer.parseInt(request.getParameter("quantity"));
            long amt = Long.parseLong(request.getParameter("amount"));
            lastOrderId = orderDao.createFullOrder(prodId, userId, rName, qty, amt,
                    receiverName, receiverPhone, address, paymentMethod, paymentStatus);
        }

        ActionForward forward = new ActionForward();
        forward.setRedirect(true);
        forward.setPath("./OrderResult.wa?order_id=" + lastOrderId + "&status=" + paymentStatus);
        return forward;
    }
}
