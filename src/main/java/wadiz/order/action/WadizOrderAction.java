package wadiz.order.action;

import java.util.List;
import java.util.Map;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.order.dao.OrderDAO;
import wadiz.cart.dao.CartDAO;
import wadiz.member.dao.MemberDAO;
import wadiz.product.dao.ProductDAO;
import wadiz.product.dto.ProductDTO;

public class WadizOrderAction implements Action {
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
        if (userId == null || userId.trim().isEmpty()) {
            userId = "guest";
        }

        OrderDAO orderDao = new OrderDAO();
        CartDAO cartDao = new CartDAO();
        ProductDAO productDao = new ProductDAO();
        MemberDAO memberDao = new MemberDAO();

        String mode = request.getParameter("mode");

        String pidStr = request.getParameter("product_id");
        if (pidStr == null || pidStr.isEmpty()) pidStr = request.getParameter("productId");
        if (pidStr == null || pidStr.isEmpty()) pidStr = request.getParameter("id");

        int productId = 423887;
        if (pidStr != null && !pidStr.isEmpty()) {
            try { productId = Integer.parseInt(pidStr.trim()); } catch (Exception ignored) {}
        }

        String rewardName = request.getParameter("reward_name");
        if (rewardName == null || rewardName.isEmpty()) rewardName = request.getParameter("rewardName");
        if (rewardName == null || rewardName.isEmpty()) rewardName = "[슈퍼얼리버드] 싱글 리워드 세트";

        String qtyStr = request.getParameter("quantity");
        int quantity = 1;
        if (qtyStr != null && !qtyStr.isEmpty()) {
            try { quantity = Math.max(1, Integer.parseInt(qtyStr.trim())); } catch (Exception ignored) {}
        }

        String unitStr = request.getParameter("unit_price");
        if (unitStr == null || unitStr.isEmpty()) unitStr = request.getParameter("price");
        long unitPrice = 39000L;
        if (unitStr != null && !unitStr.isEmpty()) {
            try { unitPrice = Long.parseLong(unitStr.replaceAll("[^0-9]", "")); } catch (Exception ignored) {}
        }

        String amtStr = request.getParameter("amount");
        if (amtStr == null || amtStr.isEmpty()) amtStr = request.getParameter("totalAmount");
        long totalAmount = unitPrice * quantity;
        if (amtStr != null && !amtStr.isEmpty()) {
            try { totalAmount = Long.parseLong(amtStr.replaceAll("[^0-9]", "")); } catch (Exception ignored) {}
        }

        if ("pay".equalsIgnoreCase(mode) || "complete".equalsIgnoreCase(mode)) {
            String receiverName = request.getParameter("receiver_name");
            if (receiverName == null || receiverName.trim().isEmpty()) {
                receiverName = (userName != null && !userName.isEmpty()) ? userName : "김재민";
            }
            String receiverPhone = request.getParameter("receiver_phone");
            if (receiverPhone == null || receiverPhone.trim().isEmpty()) {
                receiverPhone = "010-1234-5678";
            }

            String postcode = request.getParameter("postcode") != null ? request.getParameter("postcode") : "";
            String roadAddr = request.getParameter("road_address") != null ? request.getParameter("road_address") : "";
            String detailAddr = request.getParameter("detail_address") != null ? request.getParameter("detail_address") : "";
            String directAddr = request.getParameter("address") != null ? request.getParameter("address") : "";

            String fullAddress = directAddr;
            if (!roadAddr.isEmpty()) {
                fullAddress = (postcode.isEmpty() ? "" : "[" + postcode + "] ") + roadAddr + " " + detailAddr;
            }
            if (fullAddress == null || fullAddress.trim().isEmpty()) {
                fullAddress = "경기도 수원시 영통구 월드컵로";
            }

            String paymentMethod = request.getParameter("payment_method");
            if (paymentMethod == null || paymentMethod.isEmpty()) paymentMethod = "CARD";

            String paymentStatus = request.getParameter("payment_status");
            if (paymentStatus == null || paymentStatus.isEmpty()) paymentStatus = "SUCCESS";

            int newOrderId = orderDao.createFullOrder(
                productId, userId, rewardName, quantity, totalAmount,
                receiverName.trim(), receiverPhone.trim(), fullAddress.trim(),
                paymentMethod, paymentStatus
            );

            String cartIdStr = request.getParameter("cart_id");
            if (cartIdStr != null && !cartIdStr.isEmpty()) {
                try { cartDao.deleteCartItem(Integer.parseInt(cartIdStr)); } catch (Exception ignored) {}
            }

            ActionForward forward = new ActionForward();
            forward.setRedirect(true);
            if (newOrderId > 0) {
                forward.setPath("OrderDetail.wa?order_id=" + newOrderId);
            } else {
                forward.setPath("MyPage.wa?tab=orders");
            }
            return forward;
        }

        ProductDTO product = productDao.getProductById(productId);
        if (product == null) {
            List<ProductDTO> all = productDao.getProductList("ALL", "", "amount");
            if (!all.isEmpty()) product = all.get(0);
        }

        Map<String, String> userInfo = memberDao.getUserDetail(userId);

        request.setAttribute("product", product);
        request.setAttribute("userInfo", userInfo);
        request.setAttribute("rewardName", rewardName);
        request.setAttribute("unitPrice", (int) unitPrice);
        request.setAttribute("quantity", quantity);
        request.setAttribute("totalAmount", totalAmount);
        request.setAttribute("cartId", request.getParameter("cart_id"));

        ActionForward forward = new ActionForward();
        forward.setRedirect(false);
        forward.setPath("./wadiz_order.jsp");
        return forward;
    }
}
