package wadiz.maker.action;

import java.util.List;
import java.util.Map;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.maker.dao.MakerDAO;
import wadiz.product.dto.ProductDTO;

public class WadizMakerAction implements Action {
    @Override
    public ActionForward execute(HttpServletRequest request, HttpServletResponse response) throws Exception {
        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession();

        Map<String, String> loginUser = (Map<String, String>) session.getAttribute("loginUser");
        String makerId = loginUser != null ? loginUser.get("userId") : "maker1";
        String defaultMakerName = loginUser != null ? loginUser.get("name") : "와디즈공식메이커";

        MakerDAO makerDao = new MakerDAO();
        List<ProductDTO> myProjects = makerDao.getMakerProjects(makerId, defaultMakerName);

        request.setAttribute("myProjects", myProjects);
        request.setAttribute("defaultMakerName", defaultMakerName);

        ActionForward forward = new ActionForward();
        forward.setRedirect(false);    
        forward.setPath("./wadiz_maker.jsp");
        return forward;
    }
}
