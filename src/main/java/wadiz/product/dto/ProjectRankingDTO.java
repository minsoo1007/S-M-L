package wadiz.product.dto;

public class ProjectRankingDTO {
    private final int productId;
    private final String title;
    private final long value;

    public ProjectRankingDTO(int productId, String title, long value) {
        this.productId = productId;
        this.title = title;
        this.value = value;
    }

    public int getProductId() { return productId; }
    public String getTitle() { return title; }
    public long getValue() { return value; }
}
