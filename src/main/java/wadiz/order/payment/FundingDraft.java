package wadiz.order.payment;

import java.io.Serializable;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

/** 카드 등록 화면과 주문 저장 요청 사이에서 세션에 보관하는 신청서. */
public class FundingDraft implements Serializable {
    private static final long serialVersionUID = 1L;
    public final String id = UUID.randomUUID().toString();
    public final String userId;
    public String customerUid;
    public String method;
    public final String billingRequestUid = "SML_B_" + UUID.randomUUID();
    public final List<Item> items = new ArrayList<>();
    public List<Integer> savedOrderIds;
    public FundingDraft(String userId) { this.userId = userId; }
    public long total() {
        long total = 0;
        for (Item i : items) total = Math.addExact(total, i.amount);
        return total;
    }
    public static class Item implements Serializable {
        private static final long serialVersionUID = 1L;
        public final int productId, quantity, cartId;
        public final String rewardName, merchantUid;
        public final long amount;
        public Item(int productId, String rewardName, int quantity, long amount, int cartId) {
            this(productId, rewardName, quantity, amount, cartId, "V2P_" + UUID.randomUUID());
        }
        public Item(int productId, String rewardName, int quantity, long amount,
                int cartId, String merchantUid) {
            this.productId = productId; this.rewardName = rewardName;
            this.quantity = quantity; this.amount = amount;
            this.cartId = cartId; this.merchantUid = merchantUid;
        }
    }
}
