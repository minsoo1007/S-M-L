package wadiz.mail;

public enum MailType {
    RESERVATION("결제 예약 완료"), GOAL_REACHED("프로젝트 목표 달성"),
    FUNDING_SUCCESS("펀딩 성공"), FUNDING_FAILED("펀딩 실패"),
    PAYMENT_SUCCESS("결제 완료"), PAYMENT_FAILED("결제 실패"),
    SHIPPING_STARTED("배송 시작"), SHIPPING_COMPLETED("배송 완료"),
    REFUND_REQUESTED("환불 신청 접수"), REFUND_APPROVED("환불 승인"),
    REFUND_COMPLETED("환불 완료"), REFUND_REJECTED("환불 반려"),
    SETTLEMENT("정산 승인 완료");
    final String title;
    MailType(String title) { this.title = title; }
}
