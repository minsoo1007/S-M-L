package wadiz.cart.action;

import java.util.List;
import java.util.Map;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.cart.dao.CartDAO;

public class WadizCartAction implements Action {
    @Override
    public ActionForward execute(HttpServletRequest request, HttpServletResponse response) throws Exception {
        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession();

        Map<String, String> loginUser = (Map<String, String>) session.getAttribute("loginUser");
        String userId = (String) session.getAttribute("user_id");
        if (userId == null && loginUser != null) userId = loginUser.get("userId");
        if (userId == null) userId = "user1";

        CartDAO cartDao = new CartDAO();
        String mode = request.getParameter("mode");

        if ("add".equals(mode)) {
            int productId = Integer.parseInt(request.getParameter("product_id"));
            String rewardName = request.getParameter("reward_name") != null ? request.getParameter("reward_name") : "슈퍼얼리버드 리워드 패키지";
            int unitPrice = request.getParameter("unit_price") != null ? Integer.parseInt(request.getParameter("unit_price")) : 29000;
            int quantity = request.getParameter("quantity") != null ? Integer.parseInt(request.getParameter("quantity")) : 1;
            cartDao.addToCart(userId, productId, rewardName, unitPrice, quantity);
            
            if ("1".equals(request.getParameter("ajax"))) {
                response.setContentType("text/plain; charset=UTF-8");
                response.getWriter().write("OK");
                return null;
            }

            ActionForward forward = new ActionForward();
            forward.setRedirect(true);
            forward.setPath("./Cart.wa");
            return forward;
        }
        else if ("update".equals(mode)) {
            int cartId = Integer.parseInt(request.getParameter("cart_id"));
            int quantity = Integer.parseInt(request.getParameter("quantity"));
            cartDao.updateCartQuantity(cartId, quantity);

            ActionForward forward = new ActionForward();
            forward.setRedirect(true);
            forward.setPath("./Cart.wa");
            return forward;
        }
        else if ("delete".equals(mode)) {
            int cartId = Integer.parseInt(request.getParameter("cart_id"));
            cartDao.deleteCartItem(cartId);

            ActionForward forward = new ActionForward();
            forward.setRedirect(true);
            forward.setPath("./Cart.wa");
            return forward;
        }

        List<String[]> cartList = cartDao.getCartList(userId);
        request.setAttribute("cartList", cartList);

        ActionForward forward = new ActionForward();
        forward.setRedirect(false);
        forward.setPath("./wadiz_cart.jsp");
        return forward;
    }
}
