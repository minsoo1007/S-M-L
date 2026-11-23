package wadiz.maker.action;

import java.util.Map;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.maker.dao.MakerDAO;

public class WadizMakerAddAction implements Action {
    @Override
    public ActionForward execute(HttpServletRequest request, HttpServletResponse response) throws Exception {
        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession();

        Map<String, String> loginUser = (Map<String, String>) session.getAttribute("loginUser");
        String makerId = loginUser != null ? loginUser.get("userId") : "maker1";

        String title = request.getParameter("title");
        String category = request.getParameter("category");
        String makerName = request.getParameter("makerName");
        String productType = request.getParameter("productType");
        int remainingDay = Integer.parseInt(request.getParameter("remainingDay"));
        long targetAmount = Long.parseLong(request.getParameter("targetAmount"));
        int price = 25000;
        try {
            String priceParam = request.getParameter("price");
            if (priceParam != null && !priceParam.trim().isEmpty()) {
                int parsedPrice = Integer.parseInt(priceParam.trim());
                if (parsedPrice > 0) {
                    price = parsedPrice;
                }
            }
        } catch (NumberFormatException ignored) {}
        String coreMessage = request.getParameter("coreMessage");
        String thumbnailUrl = request.getParameter("thumbnailUrl");

        MakerDAO makerDao = new MakerDAO();
        makerDao.createProject(makerId, makerName, title, category, productType, remainingDay, targetAmount, price, coreMessage, thumbnailUrl);

        ActionForward forward = new ActionForward();
        forward.setRedirect(true);
        forward.setPath("./Maker.wa?added=1");
        return forward;
    }
}