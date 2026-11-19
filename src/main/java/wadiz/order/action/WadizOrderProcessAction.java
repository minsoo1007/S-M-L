package wadiz.order.action;
import wadiz.common.Action;
import wadiz.common.ActionForward;

import javax.servlet.http.*;
import wadiz.order.payment.*;

/** 카드 등록 확인 후 예약만 저장한다. 이 Action은 결제를 청구하지 않는다. */
public class WadizOrderProcessAction implements Action {
    @Override public ActionForward execute(HttpServletRequest request,HttpServletResponse response)throws Exception {
        request.setCharacterEncoding("UTF-8");
        if(!"POST".equalsIgnoreCase(request.getMethod())){response.setHeader("Allow","POST");response.sendError(405);return null;}
        HttpSession session=request.getSession(false);
        String userId=FundingWeb.user(session);
        if(userId==null){response.sendRedirect(request.getContextPath()+"/Login.wa");return null;}
        if(!FundingWeb.validCsrf(request)){response.sendError(403);return null;}
        if("cancel".equals(request.getParameter("mode"))){
            int orderId=Integer.parseInt(request.getParameter("order_id"));
            try {
                if(!new FundingService().cancelPending(orderId,userId)){response.sendError(409);return null;}
            } catch(IllegalStateException closed){response.sendError(409,"마감된 신청입니다.");return null;}
            response.sendRedirect("OrderDetail.wa?order_id="+orderId);return null;
        }
        String id=request.getParameter("reservation_id");
        FundingDraft draft=(FundingDraft)session.getAttribute("fundingReservation:"+id);
        if(draft==null||!userId.equals(draft.userId)){response.sendError(400,"주문 화면을 다시 열어주세요.");return null;}
        try {
            synchronized(draft) {
                if(draft.savedOrderIds==null) {
                    String name=request.getParameter("receiver_name");
                    String phone=request.getParameter("receiver_phone");
                    String address=request.getParameter("address");
                    if(name==null||name.isBlank()||phone==null||phone.isBlank()||address==null||address.isBlank())
                        throw new IllegalArgumentException("배송지 정보를 입력하세요.");
                    String key=request.getParameter("billingKey");
                    String method=request.getParameter("method");
                    if(key==null || key.isBlank() || key.length()>100 || !java.util.Set.of("KAKAOPAY","TOSSPAYMENTS","NHN_KCP").contains(method))
                        throw new IllegalArgumentException("결제수단을 확인하세요.");
                    PortOne api=new PortOne(request.getServletContext());
                    api.verify(key,draft.id,draft.billingRequestUid,api.value(method));
                    draft.customerUid=key;
                    draft.method=method;
                    draft.savedOrderIds=new FundingService().save(draft,name.trim(),phone.trim(),address.trim());
                    session.setAttribute("fundingReservation:"+id,draft);
                }
            }
            ActionForward f=new ActionForward();f.setRedirect(true);
            // 장바구니는 전체 결과를 마이페이지에서 확인.
            f.setPath(draft.savedOrderIds.size()>1?"./MyPage.wa?tab=orders&reserved=1"
                    :"./OrderResult.wa?order_id="+draft.savedOrderIds.get(0));return f;
        } catch(Exception e) {
            response.setStatus(400);request.setAttribute("fundingError",e.getMessage());
            ActionForward f=new ActionForward();f.setRedirect(false);f.setPath("./wadiz_funding_error.jsp");return f;
        }
    }
}
