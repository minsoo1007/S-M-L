package wadiz.maker.dto;

public class MakerProjectDTO {
    private int productId;
    private String makerId;
    private long targetAmount;
    private String status;

    public MakerProjectDTO() {}

    public int getProductId() { return productId; }
    public void setProductId(int productId) { this.productId = productId; }
    public String getMakerId() { return makerId; }
    public void setMakerId(String makerId) { this.makerId = makerId; }
    public long getTargetAmount() { return targetAmount; }
    public void setTargetAmount(long targetAmount) { this.targetAmount = targetAmount; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
}
