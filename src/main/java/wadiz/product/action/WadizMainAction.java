package wadiz.product.action;

import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.Collections;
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
    private static final int RANKING_VIEW_WINDOW_MINUTES = 30;
    private static final int RANKING_REFRESH_SECONDS = 60;
    private static final DateTimeFormatter RANKING_TIME_FORMAT = DateTimeFormatter.ofPattern("HH:mm");

    @Override
    public ActionForward execute(HttpServletRequest request, HttpServletResponse response) throws Exception {
        request.setCharacterEncoding("UTF-8");
        String partial = request.getParameter("partial");
        ProductDAO productDao = new ProductDAO();
        if ("ranking".equals(partial)) {
            response.setHeader("Cache-Control", "no-store");
            if (!loadRanking(request, productDao, request.getParameter("metric"))) {
                response.sendError(HttpServletResponse.SC_SERVICE_UNAVAILABLE);
                return null;
            }
            ActionForward forward = new ActionForward();
            forward.setPath("/wadiz_ranking_list.jsp");
            return forward;
        }

        String category = request.getParameter("category") != null ? request.getParameter("category") : "ALL";
        String keyword = request.getParameter("keyword") != null ? request.getParameter("keyword") : "";
        String sort = request.getParameter("sort") != null ? request.getParameter("sort") : "amount";
        String typeFilter = request.getParameter("type");
        if (typeFilter == null || typeFilter.isEmpty()) {
            typeFilter = "REWARD";
        }
        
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
        if ("projects".equals(partial)) {
            response.setHeader("Cache-Control", "no-store");
            forward.setPath("/wadiz_project_grid.jsp");
            return forward;
        }

        request.setAttribute("category", category);
        request.setAttribute("keyword", keyword);
        request.setAttribute("sort", sort);
        request.setAttribute("typeFilter", typeFilter);
        request.setAttribute("categoryList", productDao.getCategories());
        loadRanking(request, productDao, "views");

        forward.setPath("./wadiz_main.jsp");
        return forward;
    }

    private boolean loadRanking(HttpServletRequest request, ProductDAO productDao, String metric) {
        boolean byViews = !"rate".equals(metric);
        request.setAttribute("rankingMetric", byViews ? "views" : "rate");
        request.setAttribute("rankingRefreshSeconds", RANKING_REFRESH_SECONDS);
        try {
            request.setAttribute("rankingEntries", productDao.getTopRankings(byViews, RANKING_VIEW_WINDOW_MINUTES));
            request.setAttribute("rankingTime", LocalTime.now().format(RANKING_TIME_FORMAT));
            return true;
        } catch (Exception e) {
            request.getServletContext().log("Failed to load project ranking", e);
            request.setAttribute("rankingEntries", Collections.emptyList());
            request.setAttribute("rankingTime", "");
            return false;
        }
    }
}
