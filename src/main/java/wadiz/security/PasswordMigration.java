package wadiz.security;

import java.security.SecureRandom;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.Base64;
import java.util.Locale;
import java.util.regex.Pattern;

import wadiz.common.DBManager;

public class PasswordMigration {

    private static final SecureRandom RANDOM = new SecureRandom();

    // 프로젝트 단독 테스트에서 확인한 Argon2id 설정과 출력 형식
    private static final Pattern CURRENT_HASH = Pattern.compile(
            "\\$argon2id\\$v=19\\$m=19456,t=2,p=1\\$"
            + "[A-Za-z0-9+/]{22}\\$[A-Za-z0-9+/]{43}");

    private static final String SOCIAL_PASSWORD = "SOCIAL_OAUTH_PW";

    public static void main(String[] args) throws Exception {
        String selectSql = "SELECT user_id, password FROM wadiz_user";

        // 읽은 뒤 다른 요청이 비밀번호를 변경했다면 새 값을 덮어쓰지 않는다.
        // 기존 컬럼의 대소문자 무시 설정이 비교에 적용되지 않도록 바이트로 비교한다.
        String updateSql = "UPDATE wadiz_user SET password = ? "
                + "WHERE user_id = ? "
                + "AND CAST(password AS BINARY) = CAST(? AS BINARY)";

        int hashed = 0;
        int socialReplaced = 0;
        int alreadyHashed = 0;
        int changedMeanwhile = 0;
        int needsReview = 0;

        try (Connection conn = DBManager.getConnection()) {
            conn.setAutoCommit(false);

            try (PreparedStatement select = conn.prepareStatement(selectSql);
                 PreparedStatement update = conn.prepareStatement(updateSql);
                 ResultSet rows = select.executeQuery()) {

                while (rows.next()) {
                    String userId = rows.getString("user_id");
                    String stored = rows.getString("password");

                    if (stored == null || stored.isBlank()) {
                        needsReview++;
                        continue;
                    }

                    boolean currentHash = CURRENT_HASH.matcher(stored).matches();
                    boolean socialId = hasSocialPrefix(userId);
                    boolean replaceSocial = socialId && SOCIAL_PASSWORD.equals(stored);

                    if (currentHash) {
                        // 가입 코드 변경 후 공통 소셜 비밀번호가 이미 해싱된 경우도 처리한다.
                        if (socialId && PasswordUtil.verify(SOCIAL_PASSWORD, stored)) {
                            replaceSocial = true;
                        } else {
                            alreadyHashed++;
                            continue;
                        }
                    } else if (stored.startsWith("$")) {
                        needsReview++;
                        continue;
                    }

                    String valueToHash = replaceSocial ? randomPassword() : stored;
                    update.setString(1, PasswordUtil.hash(valueToHash));
                    update.setString(2, userId);
                    update.setString(3, stored);

                    int updated = update.executeUpdate();
                    if (updated == 0) {
                        changedMeanwhile++;
                    } else if (replaceSocial) {
                        socialReplaced++;
                    } else {
                        hashed++;
                    }
                }

                conn.commit();
            } catch (Exception e) {
                conn.rollback();
                throw new IllegalStateException(
                        "비밀번호 전환 실패. 이번 실행의 변경을 롤백했습니다.", e);
            }
        }

        System.out.println("평문 비밀번호 해싱 완료: " + hashed);
        System.out.println("소셜 공통 비밀번호 교체: " + socialReplaced);
        System.out.println("기존 Argon2id 해시 유지: " + alreadyHashed);
        System.out.println("동시 변경 또는 삭제로 건너뜀: " + changedMeanwhile);
        System.out.println("별도 확인 필요: " + needsReview);
    }

    private static boolean hasSocialPrefix(String userId) {
        String id = userId.toLowerCase(Locale.ROOT);
        return id.startsWith("kakao_")
                || id.startsWith("naver_")
                || id.startsWith("google_");
    }

    private static String randomPassword() {
        byte[] bytes = new byte[32];
        RANDOM.nextBytes(bytes);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
    }
}