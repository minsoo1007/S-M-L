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
        String typeFilter = request.getParameter("type");
        if (typeFilter == null || typeFilter.isEmpty()) {
            typeFilter = "REWARD";
        }
        
        ProductDAO productDao = new ProductDAO();
        WishDAO wishDao = new WishDAO();

        List<ProductDTO> productList = productDao.getProductList(category, keyword, sort, typeFilter);
        
        Map<String, String> loginUser = (Map<String, String>) request.getSession().getAttribute("loginUser");
        String userId = (String) request.getSession().getAttribute("user_id");
        if (userId == null && loginUser != null) userId = loginUser.get("userId");
        if (userId == null) userId = "user1";

        List<ProductDTO> myWishProducts = wishDao.getWishList(userId);
        Set<Integer> wishedIds = new HashSet<Integer>();
        for (ProductDTO wp : myWishProducts) {
            wishedIds.add(wp.getId());
        }

        request.setAttribute("productList", productList);
        request.setAttribute("wishedIds", wishedIds);

        ActionForward forward = new ActionForward();
        forward.setRedirect(false);
        if ("projects".equals(request.getParameter("partial"))) {
            response.setHeader("Cache-Control", "no-store");
            forward.setPath("/wadiz_project_grid.jsp");
            return forward;
        }

        request.setAttribute("category", category);
        request.setAttribute("keyword", keyword);
        request.setAttribute("sort", sort);
        request.setAttribute("typeFilter", typeFilter);
        request.setAttribute("categoryList", productDao.getCategories());
        request.setAttribute("topRankList", productDao.getProductList("ALL", "", "amount", "ALL"));

        forward.setPath("./wadiz_main.jsp");
        return forward;
    }
}
