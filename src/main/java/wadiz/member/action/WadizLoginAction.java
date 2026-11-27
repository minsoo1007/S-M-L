package wadiz.member.action;

import java.util.Map;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.member.dao.MemberDAO;
import java.security.SecureRandom;
import java.util.Base64;
import java.util.HashMap;
import java.util.concurrent.TimeUnit;
import wadiz.mail.MailService;

public class WadizLoginAction implements Action {
	private static final SecureRandom RESET_RANDOM = new SecureRandom();
	private static final long RESET_TTL_MILLIS = TimeUnit.MINUTES.toMillis(5);
	private static final int MAX_PENDING_RESETS = 1000;
	private static final Map<String, PasswordResetRequest> PASSWORD_RESETS = new HashMap<>();

	private static final class PasswordResetRequest {
		private final String userId;
		private final String email;
		private final long expiresAt;

		private PasswordResetRequest(String userId, String email, long expiresAt) {
			this.userId = userId;
			this.email = email;
			this.expiresAt = expiresAt;
		}
	}

	private static synchronized String issuePasswordResetToken(String userId, String email) {
		long now = System.currentTimeMillis();
		PASSWORD_RESETS.values().removeIf(reset -> reset.expiresAt <= now);

		if (PASSWORD_RESETS.size() >= MAX_PENDING_RESETS) {
			return null;
		}

		byte[] randomBytes = new byte[32];
		RESET_RANDOM.nextBytes(randomBytes);
		String token = Base64.getUrlEncoder().withoutPadding().encodeToString(randomBytes);

		PASSWORD_RESETS.put(token, new PasswordResetRequest(userId, email, now + RESET_TTL_MILLIS));
		return token;
	}
	
	private static synchronized PasswordResetRequest takePasswordResetToken(String token) {
	    PasswordResetRequest reset = PASSWORD_RESETS.remove(token);

	    if (reset == null || reset.expiresAt <= System.currentTimeMillis()) {
	        return null;
	    }

	    return reset;
	}

	private static boolean hasSocialAccountPrefix(String userId) {
		String id = userId.trim().toLowerCase(java.util.Locale.ROOT);
		return id.startsWith("kakao_") || id.startsWith("naver_") || id.startsWith("google_");
	}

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
				response.getWriter().write(
						"회원님의 아이디는 <strong style='color:#00c4c4; font-size:16px;'>" + foundId + "</strong> 입니다.");
			} else {
				response.getWriter()
						.write("<span style='color:#e03131; font-weight:700;'>일치하는 회원 정보를 찾을 수 없습니다.</span>");
			}
			return null;
		}

		if ("findPw".equals(mode)) {
			String userId = request.getParameter("userId");
			String name = request.getParameter("name");
			String phone = request.getParameter("phone");
			String resetPageUrl = System.getenv("WADIZ_PASSWORD_RESET_PAGE_URL");

			if (userId != null && name != null && phone != null && !userId.isBlank() && !name.isBlank()
					&& !phone.isBlank() && resetPageUrl != null && !resetPageUrl.isBlank()) {

				String email = memberDao.findPasswordResetEmail(userId, name, phone);

				if (email != null && !"user@wadiz.kr".equalsIgnoreCase(email) && !hasSocialAccountPrefix(userId)) {
					String token = issuePasswordResetToken(userId, email);
					if (token != null) {
						String resetUrl = resetPageUrl.trim() + "?resetToken=" + token;
						MailService.sendPasswordReset(email, resetUrl);
					}
				}
			}

			response.setContentType("text/html; charset=UTF-8");
			response.getWriter().write("재설정 가능한 계정이면 등록된 이메일로 링크를 보내드립니다.");
			return null;
		}
		
		if ("resetPassword".equals(mode)) {
		    if (!"POST".equals(request.getMethod())) {
		        response.sendError(HttpServletResponse.SC_METHOD_NOT_ALLOWED);
		        return null;
		    }

		    String token = request.getParameter("resetToken");
		    String newPassword = request.getParameter("newPassword");
		    String confirmPassword = request.getParameter("confirmPassword");

		    response.setContentType("text/plain; charset=UTF-8");

		    if (newPassword == null || newPassword.isBlank()
		            || !newPassword.equals(confirmPassword)) {
		        response.getWriter().write("새 비밀번호와 확인 입력을 확인해 주세요.");
		        return null;
		    }

		    PasswordResetRequest reset = takePasswordResetToken(token);
		    if (reset == null) {
		        response.getWriter().write(
		                "링크가 만료되었거나 이미 사용되었습니다. 재설정 링크를 다시 요청해 주세요.");
		        return null;
		    }

		    if (!memberDao.resetPassword(reset.userId, reset.email, newPassword)) {
		        response.getWriter().write(
		                "비밀번호를 변경하지 못했습니다. 재설정 링크를 다시 요청해 주세요.");
		        return null;
		    }

		    response.sendRedirect(request.getContextPath() + "/Login.wa");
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

			if (isAdmin) {
				forward.setPath("Admin.wa?tab=projects&sub=proj-1");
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
			forward.setPath(
					"Login.wa?error=1" + (returnUrl != null && !returnUrl.isEmpty() ? "&returnUrl=" + returnUrl : ""));
		}
		return forward;
	}
}