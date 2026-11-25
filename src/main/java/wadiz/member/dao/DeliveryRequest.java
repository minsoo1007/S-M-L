package wadiz.member.dao;

public enum DeliveryRequest {
    DOOR("문 앞에 놓아주세요"), SECURITY("경비실에 맡겨주세요"),
    CONTACT("배송 전 미리 연락 바랍니다"), LOCKER("택배함에 넣어주세요"), CUSTOM("직접입력");

    public final String label;
    DeliveryRequest(String label) { this.label = label; }
}
