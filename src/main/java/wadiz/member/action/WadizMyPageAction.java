package wadiz.member.action;

import java.util.List;
import java.util.Map;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.member.dao.MemberDAO;
import wadiz.order.dao.OrderDAO;
import wadiz.maker.dao.MakerDAO;
import wadiz.product.dto.ProductDTO;

public class WadizMyPageAction implements Action {
    @Override
    public ActionForward execute(HttpServletRequest request, HttpServletResponse response) throws Exception {
        request.setCharacterEncoding("UTF-8");

        HttpSession session = request.getSession();
        Map<String, String> loginUser = (Map<String, String>) session.getAttribute("loginUser");

        String userId = (String) session.getAttribute("user_id");
        String userName = (String) session.getAttribute("user_name");

        if (loginUser != null) {
            if (userId == null) userId = loginUser.get("userId") != null ? loginUser.get("userId") : loginUser.get("id");
            if (userName == null) userName = loginUser.get("name");
        }

        if (userId == null) {
            ActionForward loginForward = new ActionForward();
            loginForward.setRedirect(true);
            loginForward.setPath("Login.wa?returnUrl=MyPage.wa");
            return loginForward;
        }

        MemberDAO memberDao = new MemberDAO();
        OrderDAO orderDao = new OrderDAO();
        MakerDAO makerDao = new MakerDAO();

        String mode = request.getParameter("mode");
        String tab = request.getParameter("tab");

        if (tab != null && !tab.equals("profile")) {
            session.removeAttribute("profileVerified");
        }

        if ("cancelOrder".equals(mode)) {
            int orderId = Integer.parseInt(request.getParameter("order_id"));
            boolean canceled = orderDao.cancelOrder(orderId, userId);

            ActionForward cancelForward = new ActionForward();
            cancelForward.setRedirect(true);
            cancelForward.setPath("MyPage.wa?tab=orders&canceled=" + (canceled ? "1" : "0"));
            return cancelForward;
        }
        
        if ("cancelProject".equals(mode)) {
            int productId = Integer.parseInt(request.getParameter("product_id"));
            boolean ok = makerDao.requestCancelProject(productId, userId);

            ActionForward pf = new ActionForward();
            pf.setRedirect(true);
            pf.setPath("MyPage.wa?tab=projects&projMsg=" + (ok ? "cancel" : "expired"));
            return pf;
        }

        if ("editProject".equals(mode)) {
            int productId = Integer.parseInt(request.getParameter("product_id"));
            String newTitle = request.getParameter("edit_title");
            String newCore = request.getParameter("edit_core_message");
            boolean ok = makerDao.requestEditProject(productId, userId, newTitle, newCore);

            ActionForward pf = new ActionForward();
            pf.setRedirect(true);
            pf.setPath("MyPage.wa?tab=projects&projMsg=" + (ok ? "edit" : "expired"));
            return pf;
        }

        if ("verifyPassword".equals(mode)) {
            String checkPw = request.getParameter("check_password");
            Map<String, String> checkUser = memberDao.login(userId, checkPw);

            ActionForward forward = new ActionForward();
            forward.setRedirect(true);
            if (checkUser != null) {
                session.setAttribute("profileVerified", true);
                forward.setPath("MyPage.wa?tab=profile");
            } else {
                forward.setPath("MyPage.wa?tab=profile&pwError=1");
            }
            return forward;
        }

        if ("updateProfile".equals(mode)) {
            Boolean verified = (Boolean) session.getAttribute("profileVerified");
            if (verified == null || !verified) {
                response.setContentType("text/html; charset=UTF-8");
                response.getWriter().println("<script>alert('비밀번호 인증 후 수정이 가능합니다.'); location.href='MyPage.wa?tab=profile';</script>");
                return null;
            }

            String newName = request.getParameter("name");
            String email = request.getParameter("email");
            String phone = request.getParameter("phone");
            String address = request.getParameter("address");
            String newPw = request.getParameter("new_password");

            boolean updated = memberDao.updateUserInfo(userId, newName, email, phone, address, newPw);
            if (updated && newName != null && !newName.trim().isEmpty()) {
                session.setAttribute("user_name", newName.trim());
                if (loginUser != null) {
                    loginUser.put("name", newName.trim());
                    session.setAttribute("loginUser", loginUser);
                }
            }

            session.removeAttribute("profileVerified");

            ActionForward redirectForward = new ActionForward();
            redirectForward.setRedirect(true);
            redirectForward.setPath("MyPage.wa?tab=profile&updated=" + (updated ? "1" : "0"));
            return redirectForward;
        }

        List<String[]> orders = orderDao.getDetailedOrdersByUser(userId);
        List<ProductDTO> myProjects = makerDao.getMakerProjects(userId, userName);
        Map<String, String> userDetail = memberDao.getUserDetail(userId);

        Boolean profileVerified = (Boolean) session.getAttribute("profileVerified");
        if (profileVerified == null) profileVerified = false;

        request.setAttribute("userName", userName != null ? userName : userId);
        request.setAttribute("userId", userId);
        request.setAttribute("orders", orders);
        request.setAttribute("myProjects", myProjects);
        request.setAttribute("userDetail", userDetail);
        request.setAttribute("profileVerified", profileVerified);

        ActionForward forward = new ActionForward();
        forward.setRedirect(false);
        forward.setPath("./wadiz_mypage.jsp");
        return forward;
    }
}
