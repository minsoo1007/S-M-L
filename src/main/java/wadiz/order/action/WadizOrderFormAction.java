package wadiz.order.action;

import wadiz.common.Action;
import wadiz.common.ActionForward;

import java.util.*;
import javax.servlet.http.*;
import wadiz.product.dao.ProductDAO;
import wadiz.product.dto.ProductDTO;
import wadiz.order.payment.*;

public class WadizOrderFormAction implements Action {

    private long calcDiscountedTotal(int baseUnitPrice, int quantity) {
        long unit = baseUnitPrice > 0 ? baseUnitPrice : 25000L;
        long discount = quantity > 1 ? (quantity - 1) * 1000L : 0L;
        return Math.max(0L, Math.multiplyExact(unit, (long) quantity) - discount);
    }

    private String buildRewardLabel(String requestedReward, int quantity) {
        if (requestedReward != null && !requestedReward.isBlank()) {
            return requestedReward.trim();
        }
        long discount = quantity > 1 ? (quantity - 1) * 1000L : 0L;
        return discount > 0
                ? "본품 " + quantity + "개 (" + String.format("%,d", discount) + "원 할인)"
                : "본품 " + quantity + "개 (기본가)";
    }

    private String first(HttpServletRequest r, String... names) {
        for (String n : names) {
            String v = r.getParameter(n);
            if (v != null && !v.isBlank()) return v;
        }
        return null;
    }

    @Override
    public ActionForward execute(HttpServletRequest request, HttpServletResponse response) throws Exception {
        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession(false);
        String userId = FundingWeb.user(session);
        if (userId == null) {
            response.sendRedirect(request.getContextPath() + "/Login.wa");
            return null;
        }

        ProductDAO dao = new ProductDAO();
        FundingService service = new FundingService();
        FundingDraft draft = new FundingDraft(userId);
        Map<Integer, ProductDTO> products = new HashMap<>();

        try {
            String cartId = first(request, "cart_id");
            boolean cart = "1".equals(request.getParameter("fromCart")) || cartId != null;

            if (cart) {
                for (String[] row : new wadiz.cart.dao.CartDAO().getCartList(userId)) {
                    if (cartId != null && !cartId.equals(row[0])) continue;
                    int pid = Integer.parseInt(row[1]);
                    int quantity = Integer.parseInt(row[4]);
                    if (quantity <= 0) throw new IllegalArgumentException("수량과 금액을 확인하세요.");

                    service.checkOpen(pid);
                    ProductDTO product = dao.getProductById(pid);
                    if (product == null) throw new IllegalStateException("프로젝트 조회 실패");
                    products.put(pid, product);

                    long total = calcDiscountedTotal(product.getPrice(), quantity);
                    String rewardLabel = buildRewardLabel(row[2], quantity);
                    draft.items.add(new FundingDraft.Item(pid, rewardLabel, quantity, total, Integer.parseInt(row[0])));
                }
            } else {
                String pidStr = first(request, "id", "product_id", "productId");
                if (pidStr == null) throw new IllegalArgumentException("프로젝트 번호가 없습니다.");
                int pid = Integer.parseInt(pidStr);

                String qtyStr = first(request, "quantity");
                int quantity = qtyStr == null ? 1 : Integer.parseInt(qtyStr);
                if (quantity <= 0) throw new IllegalArgumentException("수량과 금액을 확인하세요.");

                service.checkOpen(pid);
                ProductDTO product = dao.getProductById(pid);
                if (product == null) throw new IllegalStateException("프로젝트 조회 실패");
                products.put(pid, product);

                String reward = first(request, "reward_name", "rewardName");
                String rewardLabel = buildRewardLabel(reward, quantity);
                long total = calcDiscountedTotal(product.getPrice(), quantity);
                draft.items.add(new FundingDraft.Item(pid, rewardLabel, quantity, total, 0));
            }

            if (draft.items.isEmpty()) throw new IllegalArgumentException("신청할 리워드가 없습니다.");

            for (FundingDraft.Item item : draft.items) {
                if (item.quantity <= 0 || item.amount <= 0) {
                    throw new IllegalArgumentException("수량과 금액을 확인하세요.");
                }
            }

            List<Map<String,String>> shipping = new wadiz.member.dao.ShippingAddressDAO().list(userId,true);
            request.setAttribute("defaultShipping", shipping.isEmpty() ? Collections.emptyMap() : shipping.get(0));
            session.setAttribute("fundingReservation:" + draft.id, draft);
            request.setAttribute("fundingDraft", draft);
            request.setAttribute("fundingProducts", products);
            request.setAttribute("userInfo", new wadiz.member.dao.MemberDAO().getUserDetail(userId));
            FundingWeb.csrf(session);

            ActionForward f = new ActionForward();
            f.setRedirect(false);
            f.setPath("./wadiz_order.jsp");
            return f;
        } catch (Exception e) {
            response.setStatus(400);
            request.setAttribute("fundingError", e.getMessage());
            ActionForward f = new ActionForward();
            f.setRedirect(false);
            f.setPath("./wadiz_funding_error.jsp");
            return f;
        }
    }
}
