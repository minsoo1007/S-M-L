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

        // 1. 판매자 프로젝트 취소 신청 (관리자 승인 대기 CANCEL_REQ)
        if ("cancelProject".equals(mode)) {
            int productId = Integer.parseInt(request.getParameter("product_id"));
            String cancelReason = request.getParameter("cancel_reason");
            boolean ok = makerDao.requestCancelProject(productId, userId, userName, cancelReason);

            ActionForward pf = new ActionForward();
            pf.setRedirect(true);
            pf.setPath("MyPage.wa?tab=projects&projMsg=" + (ok ? "cancel" : "expired"));
            return pf;
        }

        // 2. 판매자 프로젝트 수정 권한 신청 (관리자 승인 대기 EDIT_REQ)
        if ("editProject".equals(mode)) {
            int productId = Integer.parseInt(request.getParameter("product_id"));
            String editReason = request.getParameter("edit_reason");
            boolean ok = makerDao.requestEditPermission(productId, userId, userName, editReason);

            ActionForward pf = new ActionForward();
            pf.setRedirect(true);
            pf.setPath("MyPage.wa?tab=projects&projMsg=" + (ok ? "edit" : "expired"));
            return pf;
        }

        // 3. [신규] 관리자 수정 권한 승인(EDIT_ALLOWED) 후 실제 프로젝트 수정 반영 (금액·종료일 동시 업데이트)
        if ("applyEditProject".equals(mode)) {
            int productId = Integer.parseInt(request.getParameter("product_id"));
            String newTitle = request.getParameter("edit_title");
            String newCore = request.getParameter("edit_core_message");
            long newTarget = parseLongSafe(request.getParameter("edit_target_amount"), 0L);
            long newTotal = parseLongSafe(request.getParameter("edit_total_amount"), -1L);
            String newEndDate = request.getParameter("edit_end_date");
            int newRemDay = parseIntSafe(request.getParameter("edit_remaining_day"), 0);

            boolean ok = makerDao.applyApprovedProjectEdit(
                productId, userId, userName,
                newTitle, newCore, newTarget, newTotal, newEndDate, newRemDay
            );

            ActionForward pf = new ActionForward();
            pf.setRedirect(true);
            pf.setPath("MyPage.wa?tab=projects&projMsg=" + (ok ? "editDone" : "editDenied"));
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
        Map<Integer, String[]> projectMetaMap = makerDao.getMakerProjectMetaMap(userId, userName);
        Map<String, String> userDetail = memberDao.getUserDetail(userId);

        Boolean profileVerified = (Boolean) session.getAttribute("profileVerified");
        if (profileVerified == null) profileVerified = false;

        request.setAttribute("userName", userName != null ? userName : userId);
        request.setAttribute("userId", userId);
        request.setAttribute("orders", orders);
        request.setAttribute("myProjects", myProjects);
        request.setAttribute("projectMetaMap", projectMetaMap);
        request.setAttribute("userDetail", userDetail);
        request.setAttribute("profileVerified", profileVerified);

        ActionForward forward = new ActionForward();
        forward.setRedirect(false);
        forward.setPath("./wadiz_mypage.jsp");
        return forward;
    }

    private long parseLongSafe(String s, long def) {
        try { return Long.parseLong(s.replaceAll("[^0-9]", "")); } catch (Exception e) { return def; }
    }

    private int parseIntSafe(String s, int def) {
        try { return Integer.parseInt(s.trim()); } catch (Exception e) { return def; }
    }
}