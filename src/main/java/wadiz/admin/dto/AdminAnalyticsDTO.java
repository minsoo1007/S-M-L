package wadiz.admin.dto;

import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.Map;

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
    private String aggregatedAt;
    private long totalOrders;
    private long successfulOrders;
    private long paymentAmount;
    private long views;
    private long refundStateOrders;
    private long refundStateAmount;
    private long refundWithPaidAtOrders;
    private long refundWithPaidAtAmount;
    private long canceledOrders;
    private int pendingProjects;
    private int editRequests;
    private int cancelRequests;
    private int affectedEditRequests;
    private int affectedCancelRequests;
    private int unresolvedEditRequests;
    private int unresolvedCancelRequests;
    private Map<String, Long> projectProgress;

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
    public String getAggregatedAt() { return aggregatedAt; }
    public long getTotalOrders() { return totalOrders; }
    public long getSuccessfulOrders() { return successfulOrders; }
    public long getPaymentAmount() { return paymentAmount; }
    public long getPlatformFee() { return Math.round(paymentAmount * 0.20); }
    public long getMakerSettlement() { return paymentAmount - getPlatformFee(); }
    public long getViews() { return views; }
    public Double getPaymentViewRatio() { return views == 0 ? null : successfulOrders * 100.0 / views; }
    public long getRefundStateOrders() { return refundStateOrders; }
    public long getRefundStateAmount() { return refundStateAmount; }
    public long getRefundWithPaidAtOrders() { return refundWithPaidAtOrders; }
    public long getRefundWithPaidAtAmount() { return refundWithPaidAtAmount; }
    public long getRefundWithoutPaidAtOrders() { return refundStateOrders - refundWithPaidAtOrders; }
    public long getRefundWithoutPaidAtAmount() { return refundStateAmount - refundWithPaidAtAmount; }
    public long getCanceledOrders() { return canceledOrders; }
    public int getPendingProjects() { return pendingProjects; }
    public int getEditRequests() { return editRequests; }
    public int getCancelRequests() { return cancelRequests; }
    public int getAffectedEditRequests() { return affectedEditRequests; }
    public int getAffectedCancelRequests() { return affectedCancelRequests; }
    public int getUnresolvedEditRequests() { return unresolvedEditRequests; }
    public int getUnresolvedCancelRequests() { return unresolvedCancelRequests; }
    public Map<String, Long> getProjectProgress() { return projectProgress; }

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
    public void setAggregatedAt(String value) { this.aggregatedAt = value; }
    public void setTotalOrders(long value) { this.totalOrders = value; }
    public void setSuccessfulOrders(long value) { this.successfulOrders = value; }
    public void setPaymentAmount(long value) { this.paymentAmount = value; }
    public void setViews(long value) { this.views = value; }
    public void setRefundStateOrders(long value) { this.refundStateOrders = value; }
    public void setRefundStateAmount(long value) { this.refundStateAmount = value; }
    public void setRefundWithPaidAtOrders(long value) { this.refundWithPaidAtOrders = value; }
    public void setRefundWithPaidAtAmount(long value) { this.refundWithPaidAtAmount = value; }
    public void setCanceledOrders(long value) { this.canceledOrders = value; }
    public void setPendingProjects(int value) { this.pendingProjects = value; }
    public void setEditRequests(int value) { this.editRequests = value; }
    public void setCancelRequests(int value) { this.cancelRequests = value; }
    public void setAffectedEditRequests(int value) { this.affectedEditRequests = value; }
    public void setAffectedCancelRequests(int value) { this.affectedCancelRequests = value; }
    public void setUnresolvedEditRequests(int value) { this.unresolvedEditRequests = value; }
    public void setUnresolvedCancelRequests(int value) { this.unresolvedCancelRequests = value; }
    public void setProjectProgress(Map<String, Long> value) { this.projectProgress = value == null ? null : Collections.unmodifiableMap(new LinkedHashMap<>(value)); }
}
