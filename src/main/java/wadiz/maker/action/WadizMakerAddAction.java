package wadiz.maker.action;

import java.util.Map;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.maker.dao.MakerDAO;

public class WadizMakerAddAction implements Action {
    private static final long MAX_TARGET_AMOUNT = 9007199254740991L; // JS 정수 정밀도 한계

    @Override
    public ActionForward execute(HttpServletRequest request, HttpServletResponse response) throws Exception {
        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession();

        Map<String, String> loginUser = (Map<String, String>) session.getAttribute("loginUser");
        String makerId = loginUser != null ? loginUser.get("userId") : "maker1";

        String title = request.getParameter("title");
        String category = request.getParameter("category");
        String makerName = request.getParameter("makerName");
        int remainingDay = Integer.parseInt(request.getParameter("remainingDay"));
        long targetAmount;
        int price;
        try {
            targetAmount = parseAmount(request.getParameter("targetAmount"));
            price = Math.toIntExact(parseAmount(request.getParameter("price")));
        } catch (NumberFormatException | ArithmeticException e) {
            response.sendError(HttpServletResponse.SC_BAD_REQUEST, "금액을 올바른 숫자 형식으로 입력해 주세요.");
            return null;
        }
        if (targetAmount < 10000 || targetAmount > MAX_TARGET_AMOUNT || targetAmount % 10000 != 0) {
            response.sendError(HttpServletResponse.SC_BAD_REQUEST, "목표 펀딩 금액은 10,000원 단위로 입력해 주세요.");
            return null;
        }
        if (price < 1000 || price % 100 != 0) {
            response.sendError(HttpServletResponse.SC_BAD_REQUEST, "개당 리워드 가격은 최소 1,000원부터 100원 단위로 입력해 주세요.");
            return null;
        }
        String coreMessage = request.getParameter("coreMessage");
        String thumbnailUrl = request.getParameter("thumbnailUrl");

        MakerDAO makerDao = new MakerDAO();
        makerDao.createProject(makerId, makerName, title, category, "REWARD", remainingDay, targetAmount, price, coreMessage, thumbnailUrl);

        ActionForward forward = new ActionForward();
        forward.setRedirect(true);
        forward.setPath("./Maker.wa?added=1");
        return forward;
    }

    private long parseAmount(String value) {
        // 기존 숫자 파라미터와 쉼표가 포함된 정상적인 금액 표기 모두 지원한다.
        if (value == null || !value.matches("(?:[0-9]+|[0-9]{1,3}(?:,[0-9]{3})+)")) {
            throw new NumberFormatException("Invalid amount");
        }
        return Long.parseLong(value.replace(",", ""));
    }
}
