package wadiz.member.action;

import java.util.List;
import java.util.HashMap;
import wadiz.member.dao.DeliveryRequest;
import wadiz.member.dao.ShippingAddressDAO;
import wadiz.order.payment.FundingWeb;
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

        String socialProvider = detectSocialProvider(userId, session, loginUser);
        boolean isSocialUser = (socialProvider != null);

        MemberDAO memberDao = new MemberDAO();
        OrderDAO orderDao = new OrderDAO();
        MakerDAO makerDao = new MakerDAO();

        String mode = request.getParameter("mode");
        String tab = request.getParameter("tab");

        ShippingAddressDAO addresses = new ShippingAddressDAO();
        if ("shippingSave".equals(mode) || "shippingDelete".equals(mode) || "shippingDefault".equals(mode)) {
            if (!"POST".equals(request.getMethod()) || !FundingWeb.validCsrf(request)) {
                response.sendError(403);
                return null;
            }
            try {
                int id = Integer.parseInt(request.getParameter("address_id"));
                Map<String,String> data = new HashMap<>();
                if ("shippingSave".equals(mode)) {
                    String[] fields = {"address_name","receiver_name","receiver_phone","address","detail_address","zipcode"};
                    int[] limits = {50,50,30,255,100,5};
                    for (int i=0; i<fields.length; i++)
                        data.put(fields[i], shippingField(request, fields[i], limits[i], !"detail_address".equals(fields[i])));
                    if (!data.get("zipcode").matches("[0-9]{5}")) throw new IllegalArgumentException();
                    DeliveryRequest choice = DeliveryRequest.valueOf(shippingField(request,"request_choice",16,true));
                    data.put("delivery_request", choice == DeliveryRequest.CUSTOM
                            ? shippingField(request,"custom_request",255,true) : choice.label);
                }
                addresses.change(userId,mode,id,"1".equals(request.getParameter("make_default")),data);
            } catch (IllegalArgumentException invalid) {
                response.sendError(400,"배송지 정보와 선택한 배송지를 확인하세요.");
                return null;
            }
            response.sendRedirect("MyPage.wa?tab=shipping&addrSaved=1");
            return null;
        }

        if (tab != null && !tab.equals("profile")) {
            session.removeAttribute("profileVerified");
        }

        if ("cancelOrder".equals(mode)) {
            int orderId = Integer.parseInt(request.getParameter("order_id"));

            ActionForward cancelForward = new ActionForward();
            cancelForward.setRedirect(true);
            cancelForward.setPath("./OrderDetail.wa?order_id=" + orderId);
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

        // 3. 관리자 수정 권한 승인(EDIT_ALLOWED) 후 실제 프로젝트 수정 반영 (금액·종료일 동시 업데이트)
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

        // 4. 비밀번호 재확인 (소셜 로그인 회원은 즉시 통과)
        if ("verifyPassword".equals(mode)) {
            ActionForward forward = new ActionForward();
            forward.setRedirect(true);
            if (isSocialUser) {
                session.setAttribute("profileVerified", true);
                forward.setPath("MyPage.wa?tab=profile");
                return forward;
            }

            String checkPw = request.getParameter("check_password");
            Map<String, String> checkUser = memberDao.login(userId, checkPw);
            if (checkUser != null) {
                session.setAttribute("profileVerified", true);
                forward.setPath("MyPage.wa?tab=profile");
            } else {
                forward.setPath("MyPage.wa?tab=profile&pwError=1");
            }
            return forward;
        }

        // 5. 회원 개인정보 수정
        if ("updateProfile".equals(mode)) {
            Boolean verified = (Boolean) session.getAttribute("profileVerified");
            if (!isSocialUser && (verified == null || !verified)) {
                response.setContentType("text/html; charset=UTF-8");
                response.getWriter().println("<script>alert('비밀번호 인증 후 수정이 가능합니다.'); location.href='MyPage.wa?tab=profile';</script>");
                return null;
            }

            String newName = request.getParameter("name");
            String email = request.getParameter("email");
            String phone = request.getParameter("phone");
            String address = request.getParameter("address");
            // 소셜 로그인 회원은 비밀번호 변경을 무시
            String newPw = isSocialUser ? "" : request.getParameter("new_password");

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

        // 6. 회원 탈퇴 처리 (wadiz_withdrawn_user 이관 + user_status='WITHDRAWN' + 세션 만료)
        if ("withdraw".equals(mode)) {
            Boolean verified = (Boolean) session.getAttribute("profileVerified");
            if (!isSocialUser && (verified == null || !verified)) {
                response.setContentType("text/html; charset=UTF-8");
                response.getWriter().println("<script>alert('비밀번호 인증 후 탈퇴가 가능합니다.'); location.href='MyPage.wa?tab=profile';</script>");
                return null;
            }

            String withdrawReason = request.getParameter("withdraw_reason");
            boolean ok = memberDao.withdrawUser(userId, withdrawReason);

            response.setContentType("text/html; charset=UTF-8");
            if (ok) {
                session.invalidate();
                response.getWriter().println("<script>alert('회원 탈퇴가 정상적으로 완료되었습니다. 그동안 S-M-L을 이용해 주셔서 감사합니다.'); location.href='Main.wa';</script>");
            } else {
                response.getWriter().println("<script>alert('회원 탈퇴 처리 중 오류가 발생했습니다. 다시 시도해 주세요.'); location.href='MyPage.wa?tab=profile';</script>");
            }
            return null;
        }

        request.setAttribute("addresses", addresses.list(userId,false));
        request.setAttribute("shippingCsrf", FundingWeb.csrf(session));
        List<String[]> orders = orderDao.getDetailedOrdersByUser(userId);
        List<ProductDTO> myProjects = makerDao.getMakerProjects(userId, userName);
        Map<Integer, String[]> projectMetaMap = makerDao.getMakerProjectMetaMap(userId, userName);
        Map<String, String> userDetail = memberDao.getUserDetail(userId);

        Boolean profileVerified = (Boolean) session.getAttribute("profileVerified");
        if (profileVerified == null) profileVerified = false;
        if (isSocialUser) profileVerified = true;

        request.setAttribute("userName", userName != null ? userName : userId);
        request.setAttribute("userId", userId);
        request.setAttribute("orders", orders);
        request.setAttribute("myProjects", myProjects);
        request.setAttribute("projectMetaMap", projectMetaMap);
        request.setAttribute("userDetail", userDetail);
        request.setAttribute("profileVerified", profileVerified);
        request.setAttribute("isSocialUser", isSocialUser);
        request.setAttribute("socialProvider", socialProvider != null ? socialProvider : "");

        ActionForward forward = new ActionForward();
        forward.setRedirect(false);
        forward.setPath("./wadiz_mypage.jsp");
        return forward;
    }

    private String shippingField(HttpServletRequest request, String field, int max, boolean required) {
        String value = request.getParameter(field);
        value = value == null ? "" : value.trim();
        if ((required && value.isEmpty()) || value.codePointCount(0,value.length()) > max)
            throw new IllegalArgumentException();
        return value;
    }

    private String detectSocialProvider(String userId, HttpSession session, Map<String, String> loginUser) {
        String idLower = userId != null ? userId.toLowerCase() : "";
        if (idLower.startsWith("kakao_") || idLower.startsWith("kakao:")) return "카카오";
        if (idLower.startsWith("naver_") || idLower.startsWith("naver:")) return "네이버";
        if (idLower.startsWith("google_") || idLower.startsWith("google:")) return "구글";

        String provider = null;
        if (loginUser != null) {
            if (loginUser.get("provider") != null) provider = loginUser.get("provider");
            else if (loginUser.get("loginType") != null) provider = loginUser.get("loginType");
        }
        if (provider == null && session.getAttribute("loginType") != null) {
            provider = String.valueOf(session.getAttribute("loginType"));
        }
        if (provider != null) {
            String p = provider.toLowerCase();
            if (p.contains("kakao")) return "카카오";
            if (p.contains("naver")) return "네이버";
            if (p.contains("google")) return "구글";
        }
        return null;
    }

    private long parseLongSafe(String s, long def) {
        try { return Long.parseLong(s.replaceAll("[^0-9]", "")); } catch (Exception e) { return def; }
    }

    private int parseIntSafe(String s, int def) {
        try { return Integer.parseInt(s.trim()); } catch (Exception e) { return def; }
    }
}
