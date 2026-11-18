package wadiz.cart.dto;

public class WishDTO {
    private int wishId;
    private String userId;
    private int productId;

    public WishDTO() {}

    public int getWishId() { return wishId; }
    public void setWishId(int wishId) { this.wishId = wishId; }
    public String getUserId() { return userId; }
    public void setUserId(String userId) { this.userId = userId; }
    public int getProductId() { return productId; }
    public void setProductId(int productId) { this.productId = productId; }
}
