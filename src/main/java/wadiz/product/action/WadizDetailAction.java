package wadiz.product.action;

import java.util.List;
import java.util.Map;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.order.payment.FundingService;
import wadiz.product.dao.ProductDAO;
import wadiz.product.dao.CommentDAO;
import wadiz.product.dto.ProductDTO;
import wadiz.admin.dao.AdminDAO;

public class WadizDetailAction implements Action {
    @Override
    public ActionForward execute(HttpServletRequest request, HttpServletResponse response) throws Exception {
        String idParam = request.getParameter("id");
        int id = 423887;
        if (idParam != null && !idParam.isEmpty()) {
            try {
                id = Integer.parseInt(idParam);
            } catch (NumberFormatException ignored) {}
        }

        ProductDAO productDao = new ProductDAO();
        CommentDAO commentDao = new CommentDAO();
        AdminDAO adminDao = new AdminDAO();

        ProductDTO product = productDao.getProductById(id);

        if (product == null) {
            List<ProductDTO> all = productDao.getProductList("ALL", "", "amount");
            if (!all.isEmpty()) {
                product = all.get(0);
                id = product.getId();
            }
        }

        HttpSession session = request.getSession();
        Map<String, String> loginUser = (Map<String, String>) session.getAttribute("loginUser");
        String viewerId = (String) session.getAttribute("user_id");
        String viewerName = (String) session.getAttribute("user_name");
        if (loginUser != null) {
            if (viewerId == null) viewerId = loginUser.get("userId") != null ? loginUser.get("userId") : loginUser.get("id");
            if (viewerName == null) viewerName = loginUser.get("name");
        }
        adminDao.logProductView(viewerId, viewerName, id);

        List<String[]> comments = commentDao.getComments(id);
        List<ProductDTO> relatedList = productDao.getRelatedProducts(product != null ? product.getCategory() : "", id);

        request.setAttribute("fundingOpen", product != null && new FundingService().isOpenForFunding(id));
        request.setAttribute("product", product);
        request.setAttribute("comments", comments);
        request.setAttribute("relatedList", relatedList);

        ActionForward forward = new ActionForward();
        forward.setRedirect(false);
        forward.setPath("./wadiz_detail.jsp");
        return forward;
    }
}
