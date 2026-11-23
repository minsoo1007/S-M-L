package wadiz.common;

import java.io.IOException;
import javax.servlet.RequestDispatcher;
import javax.servlet.ServletException;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import wadiz.maker.action.WadizMakerManageAction;
import wadiz.product.action.WadizMainAction;
import wadiz.product.action.WadizDetailAction;
import wadiz.product.action.WadizCommentAddAction;
import wadiz.member.action.WadizJoinAction;
import wadiz.member.action.WadizLoginAction;
import wadiz.member.action.WadizMyPageAction;
import wadiz.cart.action.WadizCartAction;
import wadiz.cart.action.WadizWishAction;
import wadiz.order.action.WadizOrderAction;
import wadiz.order.action.WadizOrderFormAction;
import wadiz.order.action.WadizOrderProcessAction;
import wadiz.order.action.WadizOrderDetailAction;
import wadiz.delivery.action.WadizDeliveryTrackAction;
import wadiz.maker.action.WadizMakerAction;
import wadiz.maker.action.WadizMakerAddAction;
import wadiz.admin.action.WadizAdminAction;
import wadiz.admin.action.WadizAdminStatusAction;
import wadiz.admin.action.WadizSupportAction;

public class WadizFrontController extends HttpServlet {
    private static final long serialVersionUID = 1L;

    protected void doProcess(HttpServletRequest request, HttpServletResponse response) 
            throws ServletException, IOException {
        
        request.setCharacterEncoding("UTF-8");
        String RequestURI = request.getRequestURI();
        String contextPath = request.getContextPath();
        String command = RequestURI.substring(contextPath.length());
        
        ActionForward forward = null;
        Action action = null;

        // === [1. 상품 / 상세 / 댓글 영역] ===
        if (command.equals("/Main.wa")) {
            action = new WadizMainAction();
            try { forward = action.execute(request, response); } catch (Exception e) { e.printStackTrace(); }
        }
        else if (command.equals("/Detail.wa")) {
            action = new WadizDetailAction();
            try { forward = action.execute(request, response); } catch (Exception e) { e.printStackTrace(); }
        }
        else if (command.equals("/CommentAdd.wa") || command.equals("/CommentAction.wa")) {
            action = new WadizCommentAddAction();
            try { forward = action.execute(request, response); } catch (Exception e) { e.printStackTrace(); }
        }

        // === [2. 회원 / 로그인 / 마이페이지 영역] ===
        else if (command.equals("/Login.wa")) {
            forward = new ActionForward();
            forward.setRedirect(false);
            forward.setPath("./wadiz_login.jsp");
        }
        else if (command.equals("/LoginAction.wa")) {
            action = new WadizLoginAction();
            try { forward = action.execute(request, response); } catch (Exception e) { e.printStackTrace(); }
        }
        else if (command.equals("/Logout.wa")) {
            request.getSession().invalidate();
            forward = new ActionForward();
            forward.setRedirect(true);
            forward.setPath("./Main.wa");
        }
        else if (command.equals("/Join.wa")) {
            forward = new ActionForward();
            forward.setRedirect(false);
            forward.setPath("./wadiz_join.jsp");
        }
        else if (command.equals("/JoinAction.wa")) {
            action = new WadizJoinAction();
            try { forward = action.execute(request, response); } catch (Exception e) { e.printStackTrace(); }
        }
        else if (command.equals("/MyPage.wa")) {
            action = new WadizMyPageAction();
            try { forward = action.execute(request, response); } catch (Exception e) { e.printStackTrace(); }
        }

        // === [3. 장바구니 / 찜 목록 영역] ===
        else if (command.equals("/Cart.wa")) {
            action = new WadizCartAction();
            try { forward = action.execute(request, response); } catch (Exception e) { e.printStackTrace(); }
        }
        else if (command.equals("/Wish.wa")) {
            action = new WadizWishAction();
            try { forward = action.execute(request, response); } catch (Exception e) { e.printStackTrace(); }
        }

        // === [4. 주문 / 결제 영역] ===
        else if (command.equals("/OrderAction.wa")) {
            action = new WadizOrderAction();
            try { forward = action.execute(request, response); } catch (Exception e) { e.printStackTrace(); }
        }
        else if (command.equals("/OrderForm.wa") || command.equals("/Order.wa")) {
            action = new WadizOrderFormAction();
            try { forward = action.execute(request, response); } catch (Exception e) { e.printStackTrace(); }
        }
        else if (command.equals("/OrderProcess.wa")) {
            action = new WadizOrderProcessAction();
            try { forward = action.execute(request, response); } catch (Exception e) { e.printStackTrace(); }
        }
        else if (command.equals("/OrderResult.wa")) {
            action = new WadizOrderDetailAction();
            try {
                forward = action.execute(request, response);
                forward.setPath("./wadiz_order_result.jsp");
            } catch (Exception e) { e.printStackTrace(); }
        }
        else if (command.equals("/DeliveryTrack.wa")) {
            action = new WadizDeliveryTrackAction();
            try { forward = action.execute(request, response); } catch (Exception e) { throw new ServletException(e); }
        }
        else if (command.equals("/OrderDetail.wa")) {
            action = new WadizOrderDetailAction();
            try { forward = action.execute(request, response); } catch (Exception e) { e.printStackTrace(); }
        }

        // === [5. 메이커 스튜디오 영역] ===
        else if (command.equals("/Maker.wa")) {
            action = new WadizMakerAction();
            try { forward = action.execute(request, response); } catch (Exception e) { e.printStackTrace(); }
        }
        else if (command.equals("/MakerAddAction.wa") || command.equals("/MakerCreateAction.wa")) {
            action = new WadizMakerAddAction();
            try { forward = action.execute(request, response); } catch (Exception e) { e.printStackTrace(); }
        }
        
        else if (command.equals("/MakerManage.wa")) {
            action = new WadizMakerManageAction();
            try { forward = action.execute(request, response); } catch (Exception e) { e.printStackTrace(); }
        }

        // === [6. 관리자 / 고객센터 영역] ===
        else if (command.equals("/Admin.wa")) {
            action = new WadizAdminAction();
            try { forward = action.execute(request, response); } catch (Exception e) { e.printStackTrace(); }
        }
        else if (command.equals("/AdminStatusAction.wa")) {
            action = new WadizAdminStatusAction();
            try { forward = action.execute(request, response); } catch (Exception e) { e.printStackTrace(); }
        }
        else if (command.equals("/Support.wa")) {
            action = new WadizSupportAction();
            try { forward = action.execute(request, response); } catch (Exception e) { e.printStackTrace(); }
        }

        // 공통 이동 처리
        if (forward != null) {
            if (forward.isRedirect()) {
                response.sendRedirect(forward.getPath());
            } else {
                RequestDispatcher dispatcher = request.getRequestDispatcher(forward.getPath());
                dispatcher.forward(request, response);
            }
        }
    }

    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        doProcess(request, response);
    }

    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        doProcess(request, response);
    }
}
