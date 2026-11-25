package wadiz.product.dto;

public class HeroSlideDTO {
    private final String theme;
    private final String label;
    private final String title;
    private final String description;
    private final String metric;
    private final String imageUrl;
    private final String linkUrl;
    private final String buttonLabel;

    public HeroSlideDTO(String theme, String label, String title, String description,
                        String metric, String imageUrl, String linkUrl, String buttonLabel) {
        this.theme = theme;
        this.label = label;
        this.title = title;
        this.description = description;
        this.metric = metric;
        this.imageUrl = imageUrl;
        this.linkUrl = linkUrl;
        this.buttonLabel = buttonLabel;
    }

    public String getTheme() { return theme; }
    public String getLabel() { return label; }
    public String getTitle() { return title; }
    public String getDescription() { return description; }
    public String getMetric() { return metric; }
    public String getImageUrl() { return imageUrl; }
    public String getLinkUrl() { return linkUrl; }
    public String getButtonLabel() { return buttonLabel; }
}
