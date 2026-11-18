package wadiz.admin.action;

import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.admin.dao.AdminDAO;

public class WadizAdminStatusAction implements Action {
    @Override
    public ActionForward execute(HttpServletRequest request, HttpServletResponse response) throws Exception {
        request.setCharacterEncoding("UTF-8");

        int productId = Integer.parseInt(request.getParameter("productId"));
        String actionType = request.getParameter("action");
        String filter = request.getParameter("filter") != null ? request.getParameter("filter") : "ALL";

        AdminDAO adminDao = new AdminDAO();
        if ("DELETE".equals(actionType)) {
            adminDao.deleteProject(productId);
        } else {
            adminDao.updateProjectStatus(productId, actionType);
        }

        ActionForward forward = new ActionForward();
        forward.setRedirect(true);
        forward.setPath("./Admin.wa?filter=" + filter);
        return forward;
    }
}
