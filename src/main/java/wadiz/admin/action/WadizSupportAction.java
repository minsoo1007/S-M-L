package wadiz.admin.action;

import java.util.List;
import java.util.Map;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.admin.dao.SupportDAO;
import wadiz.admin.dao.AdminDAO;

public class WadizSupportAction implements Action {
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

        boolean isAdmin = "admin".equalsIgnoreCase(userId) 
                       || "ADMIN".equalsIgnoreCase(userRole) 
                       || "관리자".equals(userName);

        SupportDAO supportDao = new SupportDAO();
        String mode = request.getParameter("mode");

        if ("write".equals(mode)) {
            String writerId = (userId != null && !userId.isEmpty()) ? userId : "guest";
            String writerName = request.getParameter("writer_name");
            if (writerName == null || writerName.trim().isEmpty()) {
                writerName = (userName != null && !userName.isEmpty()) ? userName : "서포터";
            }
            String category = request.getParameter("category");
            String title = request.getParameter("title");
            String content = request.getParameter("content");
            int isSecret = "1".equals(request.getParameter("is_secret")) ? 1 : 0;

            supportDao.insertQna(category, writerId, writerName.trim(), title, content, isSecret);

            ActionForward forward = new ActionForward();
            forward.setRedirect(true);
            forward.setPath("Support.wa?tab=qna&written=1");
            return forward;
        }

        if ("answer".equals(mode) && isAdmin) {
            int qnaId = Integer.parseInt(request.getParameter("qna_id"));
            String answer = request.getParameter("answer_content");
            supportDao.answerQna(qnaId, answer);

            ActionForward forward = new ActionForward();
            forward.setRedirect(true);
            forward.setPath("Support.wa?tab=qna&answered=1");
            return forward;
        }

        if ("delete".equals(mode)) {
            int qnaId = Integer.parseInt(request.getParameter("qna_id"));
            supportDao.deleteQna(qnaId, userId != null ? userId : "", isAdmin);

            ActionForward forward = new ActionForward();
            forward.setRedirect(true);
            forward.setPath("Support.wa?tab=qna");
            return forward;
        }

        String qnaCat = request.getParameter("qnaCat") != null ? request.getParameter("qnaCat") : "ALL";
        String keyword = request.getParameter("keyword") != null ? request.getParameter("keyword") : "";

        List<String[]> qnaList = supportDao.getQnaList(qnaCat, keyword);

        AdminDAO adminDao = new AdminDAO();
        List<String[]> noticeList = adminDao.getAllNotices();
        request.setAttribute("noticeList", noticeList);
        request.setAttribute("qnaList", qnaList);
        request.setAttribute("qnaCat", qnaCat);
        request.setAttribute("keyword", keyword);
        request.setAttribute("isAdmin", isAdmin);
        request.setAttribute("currentUserId", userId != null ? userId : "");
        request.setAttribute("currentUserName", userName != null ? userName : "");

        ActionForward forward = new ActionForward();
        forward.setRedirect(false);
        forward.setPath("./wadiz_support.jsp");
        return forward;
    }
}
