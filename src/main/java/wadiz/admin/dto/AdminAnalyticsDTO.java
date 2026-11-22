package wadiz.admin.dto;

/** 종합 현황 화면에서만 사용하는 집계 결과. 업무 처리용 DTO와 분리한다. */
public class AdminAnalyticsDTO {
    private long applicationAmount;
    private int applicationOrders;
    private int billingPending;
    private int billingProcessing;
    private int billingUnknown;
    private int billingFailed;
    private int recruitingProjects;
    private int awaitingClosure;
    private int successfulProjects;
    private int failedProjects;
    private int settlementReviewProjects;
    private int paidCancelRequests;
    private int anomalySignals;
    private int lowRatingSignals;
    private int waitingQnaCount;

    public long getApplicationAmount() { return applicationAmount; }
    public int getApplicationOrders() { return applicationOrders; }
    public int getBillingPending() { return billingPending; }
    public int getBillingProcessing() { return billingProcessing; }
    public int getBillingUnknown() { return billingUnknown; }
    public int getBillingFailed() { return billingFailed; }
    public int getRecruitingProjects() { return recruitingProjects; }
    public int getAwaitingClosure() { return awaitingClosure; }
    public int getSuccessfulProjects() { return successfulProjects; }
    public int getFailedProjects() { return failedProjects; }
    public int getDecidedProjects() { return successfulProjects + failedProjects; }
    public double getFundingSuccessRate() {
        return getDecidedProjects() == 0 ? 0.0 : successfulProjects * 100.0 / getDecidedProjects();
    }
    public int getSettlementReviewProjects() { return settlementReviewProjects; }
    public int getPaidCancelRequests() { return paidCancelRequests; }
    public int getAnomalySignals() { return anomalySignals; }
    public int getLowRatingSignals() { return lowRatingSignals; }
    public int getWaitingQnaCount() { return waitingQnaCount; }

    public void setApplicationAmount(long value) { this.applicationAmount = value; }
    public void setApplicationOrders(int value) { this.applicationOrders = value; }
    public void setBillingPending(int value) { this.billingPending = value; }
    public void setBillingProcessing(int value) { this.billingProcessing = value; }
    public void setBillingUnknown(int value) { this.billingUnknown = value; }
    public void setBillingFailed(int value) { this.billingFailed = value; }
    public void setRecruitingProjects(int value) { this.recruitingProjects = value; }
    public void setAwaitingClosure(int value) { this.awaitingClosure = value; }
    public void setSuccessfulProjects(int value) { this.successfulProjects = value; }
    public void setFailedProjects(int value) { this.failedProjects = value; }
    public void setSettlementReviewProjects(int value) { this.settlementReviewProjects = value; }
    public void setPaidCancelRequests(int value) { this.paidCancelRequests = value; }
    public void setAnomalySignals(int value) { this.anomalySignals = value; }
    public void setLowRatingSignals(int value) { this.lowRatingSignals = value; }
    public void setWaitingQnaCount(int value) { this.waitingQnaCount = value; }
}
