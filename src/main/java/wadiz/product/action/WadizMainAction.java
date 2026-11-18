package wadiz.product.action;

import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.HashSet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.product.dao.ProductDAO;
import wadiz.product.dto.ProductDTO;
import wadiz.cart.dao.WishDAO;

public class WadizMainAction implements Action {
    @Override
    public ActionForward execute(HttpServletRequest request, HttpServletResponse response) throws Exception {
        request.setCharacterEncoding("UTF-8");

        String category = request.getParameter("category") != null ? request.getParameter("category") : "ALL";
        String keyword = request.getParameter("keyword") != null ? request.getParameter("keyword") : "";
        String sort = request.getParameter("sort") != null ? request.getParameter("sort") : "amount";
        String typeFilter = request.getParameter("type") != null ? request.getParameter("type") : "ALL";
        
        ProductDAO productDao = new ProductDAO();
        WishDAO wishDao = new WishDAO();

        List<String> categoryList = productDao.getCategories();
        List<ProductDTO> productList = productDao.getProductList(category, keyword, sort, typeFilter);
        List<ProductDTO> topRankList = productDao.getProductList("ALL", "", "amount", "ALL");
        
        Map<String, String> loginUser = (Map<String, String>) request.getSession().getAttribute("loginUser");
        String userId = (String) request.getSession().getAttribute("user_id");
        if (userId == null && loginUser != null) userId = loginUser.get("userId");
        if (userId == null) userId = "user1";

        List<ProductDTO> myWishProducts = wishDao.getWishList(userId);
        Set<Integer> wishedIds = new HashSet<Integer>();
        for (ProductDTO wp : myWishProducts) {
            wishedIds.add(wp.getId());
        }

        request.setAttribute("category", category);
        request.setAttribute("keyword", keyword);
        request.setAttribute("sort", sort);
        request.setAttribute("typeFilter", typeFilter);
        request.setAttribute("categoryList", categoryList);
        request.setAttribute("productList", productList);
        request.setAttribute("topRankList", topRankList);
        request.setAttribute("wishedIds", wishedIds);

        ActionForward forward = new ActionForward();
        forward.setRedirect(false);
        forward.setPath("./wadiz_main.jsp");
        return forward;
    }
}
