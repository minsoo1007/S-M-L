package wadiz.member.action;

import java.util.Map;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.member.dao.MemberDAO;

public class WadizLoginAction implements Action {
    @Override
    public ActionForward execute(HttpServletRequest request, HttpServletResponse response) throws Exception {
        request.setCharacterEncoding("UTF-8");

        String mode = request.getParameter("mode");
        MemberDAO memberDao = new MemberDAO();

        if ("findId".equals(mode)) {
            String name = request.getParameter("name");
            String phone = request.getParameter("phone");
            String foundId = memberDao.findUserId(name, phone);

            response.setContentType("text/html; charset=UTF-8");
            if (foundId != null) {
                response.getWriter().write("회원님의 아이디는 <strong style='color:#00c4c4; font-size:16px;'>" + foundId + "</strong> 입니다.");
            } else {
                response.getWriter().write("<span style='color:#e03131; font-weight:700;'>일치하는 회원 정보를 찾을 수 없습니다.</span>");
            }
            return null;
        }

        if ("findPw".equals(mode)) {
            String userId = request.getParameter("userId");
            String name = request.getParameter("name");
            String phone = request.getParameter("phone");
            String foundPw = memberDao.findUserPw(userId, name, phone);

            response.setContentType("text/html; charset=UTF-8");
            if (foundPw != null) {
                response.getWriter().write("확인된 비밀번호는 <strong style='color:#00c4c4; font-size:16px;'>" + foundPw + "</strong> 입니다.");
            } else {
                response.getWriter().write("<span style='color:#e03131; font-weight:700;'>입력하신 정보와 일치하는 계정이 없습니다.</span>");
            }
            return null;
        }

        if ("socialLogin".equals(mode)) {
            String provider = request.getParameter("provider");
            String socialEmail = request.getParameter("social_email");
            String socialName = request.getParameter("social_name");
            String returnUrl = request.getParameter("returnUrl");

            Map<String, String> socialUser = memberDao.socialLoginOrJoin(provider, socialEmail, socialName);
            if (socialUser != null && provider != null && !provider.trim().isEmpty()) {
                socialUser.put("provider", provider.trim());
            }

            HttpSession session = request.getSession();
            session.setAttribute("loginUser", socialUser);
            session.setAttribute("user_id", socialUser.get("userId"));
            session.setAttribute("user_name", socialUser.get("name"));
            session.setAttribute("role", socialUser.get("role"));
            session.setAttribute("loginType", provider != null ? provider.trim() : "SOCIAL");

            ActionForward forward = new ActionForward();
            forward.setRedirect(true);
            if (returnUrl != null && !returnUrl.trim().isEmpty()) {
                forward.setPath(returnUrl);
            } else {
                forward.setPath("Main.wa");
            }
            return forward;
        }

        String userId = request.getParameter("userId");
        String password = request.getParameter("password");
        String returnUrl = request.getParameter("returnUrl");

        Map<String, String> user = memberDao.login(userId, password);
        ActionForward forward = new ActionForward();
        forward.setRedirect(true);

        if (user != null) {
            HttpSession session = request.getSession();
            session.setAttribute("loginUser", user);
            session.setAttribute("user_id", user.get("userId"));
            session.setAttribute("user_name", user.get("name"));
            session.setAttribute("role", user.get("role"));
            session.removeAttribute("loginType");

            boolean isAdmin = "admin".equalsIgnoreCase(user.get("userId"))
                    || "ADMIN".equalsIgnoreCase(user.get("role"));

            	String ua = request.getHeader("User-Agent");
            		boolean isMobileUa = ua != null && ua.matches("(?i).*(Android|iPhone|iPad|iPod|Mobi|wv|WebView).*");
            			boolean isMobileParam = "true".equalsIgnoreCase(request.getParameter("isMobile"));
            				boolean isAppOrMobile = isMobileUa || isMobileParam;

            				if (isAdmin && !isAppOrMobile) {
            	                forward.setPath("Admin.wa?tab=dashboard&sub=dash-1");
            						} else if (returnUrl != null && !returnUrl.trim().isEmpty()) {
            							forward.setPath(returnUrl);
            						} else {
            							forward.setPath("Main.wa");
            						}
        							} else {
        								forward.setPath("Login.wa?error=1" + (returnUrl != null && !returnUrl.isEmpty() ? "&returnUrl=" + returnUrl : ""));
        							}
        					return forward;
    					}
				}