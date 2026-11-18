package wadiz.product.action;

import java.util.Map;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.product.dao.CommentDAO;

public class WadizCommentAddAction implements Action {
    @Override
    public ActionForward execute(HttpServletRequest request, HttpServletResponse response) throws Exception {
        request.setCharacterEncoding("UTF-8");

        HttpSession session = request.getSession();
        Map<String, String> loginUser = (Map<String, String>) session.getAttribute("loginUser");

        String userId = (String) session.getAttribute("user_id");
        String userName = (String) session.getAttribute("user_name");
        String userRole = (String) session.getAttribute("role");

        if (loginUser != null) {
            if (userId == null) userId = loginUser.get("userId") != null ? loginUser.get("userId") : loginUser.get("id");
            if (userName == null) userName = loginUser.get("name");
            if (userRole == null) userRole = loginUser.get("role");
        }

        if (userId == null) userId = "guest";
        if (userName == null) userName = "익명서포터";

        boolean isAdmin = "admin".equalsIgnoreCase(userId) || "ADMIN".equalsIgnoreCase(userRole);

        int productId = Integer.parseInt(request.getParameter("id"));
        String mode = request.getParameter("mode");
        CommentDAO commentDao = new CommentDAO();

        if ("delete".equals(mode)) {
            int commentId = Integer.parseInt(request.getParameter("comment_id"));
            commentDao.deleteReview(commentId, userId, isAdmin);
        } else {
            String content = request.getParameter("content");
            int rating = 5;
            if (request.getParameter("rating") != null) {
                try {
                    rating = Integer.parseInt(request.getParameter("rating"));
                } catch (NumberFormatException ignored) {}
            }
            if (content != null && !content.trim().isEmpty()) {
                commentDao.addReview(productId, userId, userName, rating, content.trim());
            }
        }

        ActionForward forward = new ActionForward();
        forward.setRedirect(true);
        forward.setPath("Detail.wa?id=" + productId + "#community");
        return forward;
    }
}
