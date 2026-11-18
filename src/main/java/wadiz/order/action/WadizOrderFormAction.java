package wadiz.order.action;

import java.util.List;
import java.util.Map;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.member.dao.MemberDAO;
import wadiz.cart.dao.CartDAO;
import wadiz.product.dao.ProductDAO;
import wadiz.product.dto.ProductDTO;

public class WadizOrderFormAction implements Action {
    @Override
    public ActionForward execute(HttpServletRequest request, HttpServletResponse response) throws Exception {
        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession();

        Map<String, String> loginUser = (Map<String, String>) session.getAttribute("loginUser");
        String userId = (String) session.getAttribute("user_id");
        if (userId == null && loginUser != null) userId = loginUser.get("userId");
        if (userId == null) userId = "user1";

        MemberDAO memberDao = new MemberDAO();
        CartDAO cartDao = new CartDAO();
        ProductDAO productDao = new ProductDAO();

        Map<String, String> userInfo = memberDao.getUserDetail(userId);

        String fromCart = request.getParameter("fromCart");
        if ("1".equals(fromCart)) {
            List<String[]> cartList = cartDao.getCartList(userId);
            request.setAttribute("cartList", cartList);
            request.setAttribute("fromCart", "1");
        } else {
            int productId = request.getParameter("id") != null ? Integer.parseInt(request.getParameter("id")) : 423887;
            String rewardName = request.getParameter("reward_name") != null ? request.getParameter("reward_name") : "[얼리버드] 스페셜 리워드 구성";
            int quantity = request.getParameter("quantity") != null ? Integer.parseInt(request.getParameter("quantity")) : 1;
            long amount = request.getParameter("amount") != null ? Long.parseLong(request.getParameter("amount")) : 29000L;

            ProductDTO product = productDao.getProductById(productId);
            request.setAttribute("product", product);
            request.setAttribute("rewardName", rewardName);
            request.setAttribute("quantity", quantity);
            request.setAttribute("amount", amount);
            request.setAttribute("fromCart", "0");
        }

        request.setAttribute("userInfo", userInfo);

        ActionForward forward = new ActionForward();
        forward.setRedirect(false);
        forward.setPath("./wadiz_order.jsp");
        return forward;
    }
}
