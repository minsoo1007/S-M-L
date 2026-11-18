package wadiz.admin.dto;

public class SupportDTO {
    private int qnaId;
    private String category;
    private String userId;
    private String userName;
    private String title;
    private String content;
    private int isSecret;
    private String answer;
    private String status;

    public SupportDTO() {}

    public int getQnaId() { return qnaId; }
    public void setQnaId(int qnaId) { this.qnaId = qnaId; }
    public String getCategory() { return category; }
    public void setCategory(String category) { this.category = category; }
    public String getUserId() { return userId; }
    public void setUserId(String userId) { this.userId = userId; }
    public String getUserName() { return userName; }
    public void setUserName(String userName) { this.userName = userName; }
    public String getTitle() { return title; }
    public void setTitle(String title) { this.title = title; }
    public String getContent() { return content; }
    public void setContent(String content) { this.content = content; }
    public int getIsSecret() { return isSecret; }
    public void setIsSecret(int isSecret) { this.isSecret = isSecret; }
    public String getAnswer() { return answer; }
    public void setAnswer(String answer) { this.answer = answer; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
}
