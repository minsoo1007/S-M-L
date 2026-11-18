package wadiz.member.action;

import java.io.PrintWriter;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.member.dao.MemberDAO;

public class WadizJoinAction implements Action {
    @Override
    public ActionForward execute(HttpServletRequest request, HttpServletResponse response) throws Exception {
        request.setCharacterEncoding("UTF-8");

        String mode = request.getParameter("mode");
        MemberDAO memberDao = new MemberDAO();

        if ("checkId".equals(mode)) {
            String checkId = request.getParameter("userId");
            boolean exists = memberDao.checkUserIdExists(checkId != null ? checkId.trim() : "");

            response.setContentType("text/plain; charset=UTF-8");
            response.getWriter().write(exists ? "EXIST" : "AVAILABLE");
            return null;
        }

        String userId = request.getParameter("userId");
        String password = request.getParameter("password");
        String name = request.getParameter("name");
        String email = request.getParameter("email");
        String phone = request.getParameter("phone");
        String address = request.getParameter("address");
        String role = request.getParameter("role");

        boolean result = memberDao.joinUser(userId, password, name, email, phone, address, role);

        if (result) {
            response.setContentType("text/html; charset=UTF-8");
            PrintWriter out = response.getWriter();
            out.println("<script>");
            out.println("alert('회원가입이 완료되었습니다! 로그인해 주세요.');");
            out.println("location.href='Login.wa';");
            out.println("</script>");
            out.close();
            return null;
        } else {
            response.setContentType("text/html; charset=UTF-8");
            PrintWriter out = response.getWriter();
            out.println("<script>");
            out.println("alert('이미 사용 중인 아이디이거나 가입 중 오류가 발생했습니다.');");
            out.println("history.back();");
            out.println("</script>");
            out.close();
            return null;
        }
    }
}
