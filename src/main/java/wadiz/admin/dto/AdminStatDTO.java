package wadiz.admin.dto;

public class AdminStatDTO {
    // 기존 필드 유지
    private int totalProjects;
    private int pendingProjects;
    private int totalOrders;
    private int successfulOrders;
    private int canceledOrders;
    private boolean summaryAvailable;

    // 프로젝트 라이프사이클 통계
    private int approvedProjects;
    private int rejectedProjects;
    private int closedProjects;

    // 매출 · 정산(20% / 80%) · 환불 통계
    private long totalGmv;          // 성공 결제 총액
    private long platformFee;       // 플랫폼 수수료 (20%)
    private long makerSettlement;   // 메이커 정산 예정/확정액 (80%)
    private long refundedAmount;    // 환불 총액
    private int refundCount;        // 환불 건수

    // 회원 · 트래픽 · CS 지표
    private int totalMembers;
    private int totalViews;
    private double conversionRate;  // 조회 대비 결제 전환율 (%)
    private int waitingQnaCount;
    private int totalComments;
    
    private int editReqProjects;
    private int cancelReqProjects;

    public AdminStatDTO() {}

    public int getTotalProjects() { return totalProjects; }
    public void setTotalProjects(int totalProjects) { this.totalProjects = totalProjects; }

    public int getPendingProjects() { return pendingProjects; }
    public void setPendingProjects(int pendingProjects) { this.pendingProjects = pendingProjects; }

    public int getTotalOrders() { return totalOrders; }
    public void setTotalOrders(int totalOrders) { this.totalOrders = totalOrders; }

    public int getSuccessfulOrders() { return successfulOrders; }
    public void setSuccessfulOrders(int successfulOrders) { this.successfulOrders = successfulOrders; }

    public int getCanceledOrders() { return canceledOrders; }
    public void setCanceledOrders(int canceledOrders) { this.canceledOrders = canceledOrders; }

    public boolean isSummaryAvailable() { return summaryAvailable; }
    public void setSummaryAvailable(boolean summaryAvailable) { this.summaryAvailable = summaryAvailable; }

    public int getApprovedProjects() { return approvedProjects; }
    public void setApprovedProjects(int approvedProjects) { this.approvedProjects = approvedProjects; }

    public int getRejectedProjects() { return rejectedProjects; }
    public void setRejectedProjects(int rejectedProjects) { this.rejectedProjects = rejectedProjects; }

    public int getClosedProjects() { return closedProjects; }
    public void setClosedProjects(int closedProjects) { this.closedProjects = closedProjects; }

    public long getTotalGmv() { return totalGmv; }
    public void setTotalGmv(long totalGmv) { this.totalGmv = totalGmv; }

    public long getPlatformFee() { return platformFee; }
    public void setPlatformFee(long platformFee) { this.platformFee = platformFee; }

    public long getMakerSettlement() { return makerSettlement; }
    public void setMakerSettlement(long makerSettlement) { this.makerSettlement = makerSettlement; }

    public long getRefundedAmount() { return refundedAmount; }
    public void setRefundedAmount(long refundedAmount) { this.refundedAmount = refundedAmount; }

    public int getRefundCount() { return refundCount; }
    public void setRefundCount(int refundCount) { this.refundCount = refundCount; }

    public int getTotalMembers() { return totalMembers; }
    public void setTotalMembers(int totalMembers) { this.totalMembers = totalMembers; }

    public int getTotalViews() { return totalViews; }
    public void setTotalViews(int totalViews) { this.totalViews = totalViews; }

    public double getConversionRate() { return conversionRate; }
    public void setConversionRate(double conversionRate) { this.conversionRate = conversionRate; }

    public int getWaitingQnaCount() { return waitingQnaCount; }
    public void setWaitingQnaCount(int waitingQnaCount) { this.waitingQnaCount = waitingQnaCount; }

    public int getTotalComments() { return totalComments; }
    public void setTotalComments(int totalComments) { this.totalComments = totalComments; }
    
    public int getEditReqProjects() { return editReqProjects; }
    public void setEditReqProjects(int editReqProjects) { this.editReqProjects = editReqProjects; }

    public int getCancelReqProjects() { return cancelReqProjects; }
    public void setCancelReqProjects(int cancelReqProjects) { this.cancelReqProjects = cancelReqProjects; }

    public int getChangeReqProjects() { return editReqProjects + cancelReqProjects; }
}
