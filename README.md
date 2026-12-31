# S-M-L

Java와 JSP로 만든 크라우드 펀딩 웹 서비스입니다. 메이커가 프로젝트를 등록하면 관리자가 심사하고, 승인된 프로젝트에 서포터가 펀딩합니다.

4인 팀 프로젝트이며, 이 저장소는 팀 저장소의 커밋 기록을 포함한 개인 포트폴리오용 사본입니다.

| 항목 | 내용 |
| --- | --- |
| 개발 기간 | 2026.10.16 ~ 2026.12.01 |
| 인원 | 4명 |
| 내 역할 | 팀장, 발표, 설계와 초기 화면, 관리자 페이지 개발 |
| 내 커밋 | 전체 233개 중 54개 (병합 커밋 28개 포함) |

## 기술 스택

| 구분 | 사용 기술 |
| --- | --- |
| Backend | Java 11, Servlet/JSP, JDBC |
| Frontend | HTML, CSS, JavaScript |
| Database | MySQL |
| Server | Apache Tomcat 9 |
| 외부 연동 | PortOne(결제), Gemini API(AI 답변), 카카오·네이버·구글 로그인, 배송 조회 API |
| 협업 | Git, GitHub, Figma, Eclipse |

## 팀 전체 주요 기능

- **서포터**: 프로젝트 검색, 찜, 장바구니, 펀딩 결제, 주문·배송 조회, 환불 신청
- **메이커**: 프로젝트 등록, 수정·취소 신청, 프로젝트 관리
- **관리자**: 프로젝트 심사, 회원·결제·정산 관리, 통계, 고객센터 운영
- **공통**: 소셜 로그인, 알림, 이메일 발송, AI 챗봇, 반응형 화면

## 내가 맡은 기능

### 1. 설계와 초기 화면

- Figma로 화면 흐름도, MVC Model 2 구조도, ERD 작성
- 메인, 마이페이지, 장바구니, 주문으로 이어지는 JSP 화면과 DB 연동 구현

관련 코드: [`wadiz_cart.jsp`](src/main/webapp/wadiz_cart.jsp), [`wadiz_order.jsp`](src/main/webapp/wadiz_order.jsp), [`wadiz_mypage.jsp`](src/main/webapp/wadiz_mypage.jsp)

### 2. 프로젝트 심사 (관리자)

- 메이커의 수정·취소 신청을 승인하거나 반려하는 처리 흐름 구현
- 승인 시 해당 프로젝트의 결제·예약 주문을 DB에서 환불 상태로 일괄 변경하고, 메이커와 구매자에게 알림 등록
- 처리 이력과 관리자 작업 기록 저장
- 여러 건을 선택해 한 번에 승인·반려하는 기능과 검색, 필터, 정렬 추가

관련 코드: [`AdminDAO.java`](src/main/java/wadiz/admin/dao/AdminDAO.java), [`WadizAdminStatusAction.java`](src/main/java/wadiz/admin/action/WadizAdminStatusAction.java), [`wadiz_admin.jsp`](src/main/webapp/wadiz_admin.jsp)

### 3. 고객센터와 결제 관리 화면 (관리자)

- 신고 목록 조회와 답변 등록 기능 구현
- 1:1 문의, 신고, 리뷰를 목록에서 바로 처리하는 모달 화면 구현
- 이상 거래의 승인·취소 사유 입력 화면 구현
- 문의, 리뷰, 신고, 공지 목록에 검색, 필터, 정렬 추가

관련 코드: [`wadiz_admin.js`](src/main/webapp/js/wadiz_admin.js), [`wadiz_admin.jsp`](src/main/webapp/wadiz_admin.jsp)

### 4. 알림

- 관리자에게는 심사 대기와 미답변 문의를, 메이커에게는 승인·반려 결과를 보여주도록 알림 조회 확장
- 알림 전체 삭제와 닫기 버튼 추가, 새로고침하면 읽음·삭제 상태가 풀리던 문제 수정

관련 코드: [`ProductDAO.java`](src/main/java/wadiz/product/dao/ProductDAO.java), [`wadiz_notify.js`](src/main/webapp/js/wadiz_notify.js)

### 5. 마이페이지 프로젝트 신청

- 메이커가 마이페이지에서 프로젝트 수정·취소를 신청하는 기능의 첫 버전 구현
- 진행 기간이 끝난 프로젝트는 신청할 수 없도록 제한

관련 코드: [`MakerDAO.java`](src/main/java/wadiz/maker/dao/MakerDAO.java), [`WadizMyPageAction.java`](src/main/java/wadiz/member/action/WadizMyPageAction.java)

### 6. 반응형 화면과 접근 제한

- 화면 너비에 따라 상품 카드 열 수와 배너 높이가 바뀌는 공통 CSS 작성
- 약관 이미지를 팝업으로 보여주는 기능 추가
- 모바일이나 좁은 화면에서는 관리자 화면을 가리고, 모바일로 로그인한 관리자는 메인으로 이동하도록 처리

관련 코드: [`responsive.css`](src/main/webapp/css/responsive.css), [`WadizLoginAction.java`](src/main/java/wadiz/member/action/WadizLoginAction.java)

### 7. AI 검색 화면

- 고객센터의 AI 질문·답변 화면 첫 버전 구현
- 관리자 첫 화면에 AI 검색창을 추가하고, 연결이 안 될 때는 운영 브리핑을 대신 표시

관련 코드: [`wadiz_support.js`](src/main/webapp/js/wadiz_support.js), [`wadiz_admin.js`](src/main/webapp/js/wadiz_admin.js)

## 문제 해결

### 등록·삭제 후 변경 내용이 화면에 바로 보이지 않는 문제

- **원인**: DB를 처리한 뒤 JSP로 바로 이동해 목록을 다시 조회하지 않았습니다.
- **해결**: `ActionForward`에 redirect와 `.wa` 주소를 지정했습니다. `WadizFrontController`가 새 요청을 받아 조회 Action을 다시 실행하므로 최신 데이터가 표시됩니다.

### 수집한 상품 데이터만으로는 서비스를 만들 수 없는 문제

- **원인**: 웹 페이지에서 수집할 수 있는 것은 상품 정보뿐이고 회원, 장바구니, 주문 데이터는 없었습니다.
- **해결**: 회원, 장바구니, 주문·결제, 심사, 정산 테이블을 추가해 ERD를 다시 설계했습니다.

## 구조

MVC Model 2 패턴입니다. `*.wa` 요청은 모두 `WadizFrontController`가 받습니다.

```text
브라우저 → WadizFrontController → Action → DAO → MySQL
                                    ↓
                                   JSP
```

```text
src/main/java/wadiz
├── admin      관리자, 고객센터
├── cart       장바구니, 찜
├── common     FrontController, DB 연결, AI 서블릿
├── delivery   배송 조회
├── mail       이메일 발송
├── maker      메이커 프로젝트
├── member     회원, 로그인, 마이페이지
├── order      주문, 결제
├── product    상품, 검색, 댓글
└── security   비밀번호 해싱
```

## 실행 안내

기본 테이블을 만드는 SQL 파일이 포함되어 있지 않아, 저장소를 받은 상태로는 바로 실행되지 않습니다. 필요한 환경은 다음과 같습니다.

1. JDK 11, Apache Tomcat 9, MySQL
2. `wadiz_db` 데이터베이스와 `DBManager.java`의 접속 정보 설정
3. `WEB-INF/portone.properties`, `WEB-INF/delivery.properties`에 본인이 발급받은 키 입력 (공개 저장소에는 커밋하지 않기)

## 안내

학습용 팀 프로젝트이며 와디즈(Wadiz)와 관련이 없습니다. 화면 구성과 상품 데이터는 와디즈 웹 페이지를 참고했습니다.
