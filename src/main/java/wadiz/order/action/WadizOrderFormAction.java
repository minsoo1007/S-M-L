package wadiz.order.action;
import wadiz.common.Action;
import wadiz.common.ActionForward;

import java.util.*;
import javax.servlet.http.*;
import wadiz.product.dao.ProductDAO;
import wadiz.product.dto.ProductDTO;
import wadiz.order.payment.*;

public class WadizOrderFormAction implements Action {
    private long unitPrice(String reward) {
        switch(reward) {
            case "[슈퍼얼리버드] 싱글 리워드 세트 (35% 혜택)": return 39000;
            case "[얼리버드] 더블 리워드 세트 (42% 혜택)": return 69000;
            case "[VIP 풀패키지] 패밀리 에디션 (50% 혜택)": return 99000;
            default: throw new IllegalArgumentException("리워드 정보를 확인하세요.");
        }
    }
    private String first(HttpServletRequest r,String... names) {
        for(String n:names){String v=r.getParameter(n);if(v!=null&&!v.isBlank())return v;}
        return null;
    }
    @Override public ActionForward execute(HttpServletRequest request,HttpServletResponse response)throws Exception {
        request.setCharacterEncoding("UTF-8");
        HttpSession session=request.getSession(false);
        String userId=FundingWeb.user(session);
        if(userId==null){response.sendRedirect(request.getContextPath()+"/Login.wa");return null;}
        ProductDAO dao=new ProductDAO();
        FundingDraft draft=new FundingDraft(userId);
        try {
            String cartId=first(request,"cart_id");
            boolean cart="1".equals(request.getParameter("fromCart"))||cartId!=null;
            if(cart) {
                for(String[] row:new wadiz.cart.dao.CartDAO().getCartList(userId)) {
                    if(cartId!=null&&!cartId.equals(row[0]))continue;
                    int quantity=Integer.parseInt(row[4]);
                    draft.items.add(new FundingDraft.Item(Integer.parseInt(row[1]),row[2],quantity,
                            Math.multiplyExact(unitPrice(row[2]),quantity),Integer.parseInt(row[0])));
                }
            } else {
                String pid=first(request,"id","product_id","productId");
                if(pid==null)throw new IllegalArgumentException("프로젝트 번호가 없습니다.");
                String qty=first(request,"quantity");
                int quantity=qty==null?1:Integer.parseInt(qty);
                String reward=first(request,"reward_name","rewardName");
                if(reward==null)throw new IllegalArgumentException("리워드를 선택하세요.");
                long total=Math.multiplyExact(unitPrice(reward),quantity);
                draft.items.add(new FundingDraft.Item(Integer.parseInt(pid),reward,quantity,total,0));
            }
            if(draft.items.isEmpty())throw new IllegalArgumentException("신청할 리워드가 없습니다.");
            Map<Integer,ProductDTO> products=new HashMap<>();
            FundingService service=new FundingService();
            for(FundingDraft.Item item:draft.items) {
                if(item.quantity<=0||item.amount<=0)throw new IllegalArgumentException("수량과 금액을 확인하세요.");
                service.checkOpen(item.productId);
                ProductDTO product=dao.getProductById(item.productId);
                if(product==null)throw new IllegalStateException("프로젝트 조회 실패");
                products.put(item.productId,product);
            }
            session.setAttribute("fundingReservation:"+draft.id,draft);
            request.setAttribute("fundingDraft",draft);
            request.setAttribute("fundingProducts",products);
            request.setAttribute("userInfo",new wadiz.member.dao.MemberDAO().getUserDetail(userId));
            FundingWeb.csrf(session);
            ActionForward f=new ActionForward();f.setRedirect(false);f.setPath("./wadiz_order.jsp");return f;
        } catch(Exception e) {
            response.setStatus(400);request.setAttribute("fundingError",e.getMessage());
            ActionForward f=new ActionForward();f.setRedirect(false);f.setPath("./wadiz_funding_error.jsp");return f;
        }
    }
}
