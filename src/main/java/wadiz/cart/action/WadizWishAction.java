package wadiz.cart.action;

import java.util.List;
import java.util.Map;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.cart.dao.WishDAO;
import wadiz.product.dto.ProductDTO;

public class WadizWishAction implements Action {
    @Override
    public ActionForward execute(HttpServletRequest request, HttpServletResponse response) throws Exception {
        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession();

        Map<String, String> loginUser = (Map<String, String>) session.getAttribute("loginUser");
        String userId = (String) session.getAttribute("user_id");
        if (userId == null && loginUser != null) userId = loginUser.get("userId");
        if (userId == null) userId = "user1";

        WishDAO wishDao = new WishDAO();
        String mode = request.getParameter("mode");

        if ("toggle".equals(mode)) {
            int productId = Integer.parseInt(request.getParameter("product_id"));
            wishDao.toggleWish(userId, productId);

            if ("1".equals(request.getParameter("ajax"))) {
                response.setContentType("text/plain; charset=UTF-8");
                response.getWriter().write("OK");
                return null;
            }

            ActionForward forward = new ActionForward();
            forward.setRedirect(true);
            forward.setPath("./Wish.wa");
            return forward;
        }

        List<ProductDTO> wishList = wishDao.getWishList(userId);
        request.setAttribute("wishList", wishList);

        ActionForward forward = new ActionForward();
        forward.setRedirect(false);
        forward.setPath("./wadiz_wishlist.jsp");
        return forward;
    }
}
