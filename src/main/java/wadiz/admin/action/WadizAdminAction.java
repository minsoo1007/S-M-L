package wadiz.admin.action;

import java.util.List;
import java.util.Map;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.admin.dao.AdminDAO;
import wadiz.product.dao.CommentDAO;
import wadiz.product.dto.ProductDTO;

public class WadizAdminAction implements Action {
    @Override
    public ActionForward execute(HttpServletRequest request, HttpServletResponse response) throws Exception {
        request.setCharacterEncoding("UTF-8");
        AdminDAO adminDao = new AdminDAO();
        CommentDAO commentDao = new CommentDAO();

        String mode = request.getParameter("mode");
        if ("deleteComment".equals(mode)) {
            int commentId = Integer.parseInt(request.getParameter("comment_id"));
            commentDao.deleteReview(commentId, "admin", true);

            ActionForward delForward = new ActionForward();
            delForward.setRedirect(true);
            delForward.setPath("Admin.wa?tab=inquiries");
            return delForward;
        }

        String filter = request.getParameter("filter");
        if (filter == null || filter.isEmpty()) {
            filter = "ALL";
        }

        List<ProductDTO> adminList = adminDao.getAdminProjects(filter);
        Map<Integer, String> createdDates = adminDao.getProjectCreatedDates();
        List<String[]> orderLogs = adminDao.getAllOrderLogs();
        List<String[]> viewLogs = adminDao.getAllViewLogs();
        List<String[]> commentLogs = adminDao.getAllCommentLogs();

        request.setAttribute("adminList", adminList);
        request.setAttribute("createdDates", createdDates);
        request.setAttribute("orderLogs", orderLogs);
        request.setAttribute("viewLogs", viewLogs);
        request.setAttribute("commentLogs", commentLogs);
        request.setAttribute("filter", filter);

        ActionForward forward = new ActionForward();
        forward.setRedirect(false);
        forward.setPath("./wadiz_admin.jsp");
        return forward;
    }
}
