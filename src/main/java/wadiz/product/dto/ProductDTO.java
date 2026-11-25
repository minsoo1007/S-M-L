package wadiz.product.dto;

public class ProductDTO {
    private int id;
    private String title;
    private String category;
    private String maker;
    private long totalAmount;
    private int achievementRate;
    private int supporters;
    private int remainingDay;
    private String productType;
    private String coreMessage;
    private String thumbnailUrl;

    // 확장 필드 (메이커/관리자/개당 가격용)
    private String status = "APPROVED";
    private long targetAmount = 1000000;
    private int price = 25000;
    private String fundingState = "OPEN";
    private boolean fundingOpen = true;
    private java.time.LocalDate fundingEndDate;
    private int trendingRank;
    private double recentRateIncrease;

    public ProductDTO() {}

    // 기존 호환용 11개 파라미터 생성자
    public ProductDTO(int id, String title, String category, String maker, long totalAmount,
                      int achievementRate, int supporters, int remainingDay,
                      String productType, String coreMessage, String thumbnailUrl) {
        this.id = id;
        this.title = title;
        this.category = category;
        this.maker = maker;
        this.totalAmount = totalAmount;
        this.achievementRate = achievementRate;
        this.supporters = supporters;
        this.remainingDay = remainingDay;
        this.productType = productType;
        this.coreMessage = coreMessage;
        this.thumbnailUrl = thumbnailUrl;
    }

    // 상태 포함 13개 파라미터 생성자
    public ProductDTO(int id, String title, String category, String maker, long totalAmount,
                      int achievementRate, int supporters, int remainingDay,
                      String productType, String coreMessage, String thumbnailUrl,
                      String status, long targetAmount) {
        this(id, title, category, maker, totalAmount, achievementRate, supporters, remainingDay, productType, coreMessage, thumbnailUrl);
        this.status = status != null ? status : "APPROVED";
        this.targetAmount = targetAmount > 0 ? targetAmount : 1000000;
    }

    public int getId() { return id; }
    public String getTitle() { return title; }
    public String getCategory() { return category; }
    public String getMaker() { return maker; }
    public long getTotalAmount() { return totalAmount; }
    public int getAchievementRate() { return achievementRate; }
    public int getSupporters() { return supporters; }
    public int getRemainingDay() { return remainingDay; }
    public String getProductType() { return productType; }
    public String getCoreMessage() { return coreMessage; }
    public String getThumbnailUrl() { return thumbnailUrl; }
    public String getStatus() { return status; }
    public long getTargetAmount() { return targetAmount; }
    public int getPrice() { return price > 0 ? price : 25000; }
    public String getFundingState() { return fundingState; }
    public void setFundingState(String fundingState) { this.fundingState = fundingState; }
    public boolean isFundingOpen() { return fundingOpen; }
    public void setFundingOpen(boolean fundingOpen) { this.fundingOpen = fundingOpen; }
    public java.time.LocalDate getFundingEndDate() { return fundingEndDate; }
    public void setFundingEndDate(java.time.LocalDate fundingEndDate) { this.fundingEndDate = fundingEndDate; }
    public int getTrendingRank() { return trendingRank; }
    public void setTrendingRank(int trendingRank) { this.trendingRank = trendingRank; }
    public double getRecentRateIncrease() { return recentRateIncrease; }
    public void setRecentRateIncrease(double recentRateIncrease) { this.recentRateIncrease = recentRateIncrease; }

    public void setPrice(int price) {
        this.price = price > 0 ? price : 25000;
    }
}
