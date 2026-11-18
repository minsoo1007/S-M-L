package wadiz.admin.dto;

public class AdminStatDTO {
    private int totalProjects;
    private int pendingProjects;
    private int totalOrders;

    public AdminStatDTO() {}

    public int getTotalProjects() { return totalProjects; }
    public void setTotalProjects(int totalProjects) { this.totalProjects = totalProjects; }
    public int getPendingProjects() { return pendingProjects; }
    public void setPendingProjects(int pendingProjects) { this.pendingProjects = pendingProjects; }
    public int getTotalOrders() { return totalOrders; }
    public void setTotalOrders(int totalOrders) { this.totalOrders = totalOrders; }
}
