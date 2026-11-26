package wadiz.security;

import com.password4j.Password;
import com.password4j.Argon2Function;
import com.password4j.types.Argon2;

public class PasswordUtil {

    private static final Argon2Function ARGON2 =
        Argon2Function.getInstance(
            19456,
            2,
            1,
            32,
            Argon2.ID,
            19
        );

    // 비밀번호 해싱
    public static String hash(String password) {

        return Password.hash(password)
                .addRandomSalt(16)
                .with(ARGON2)
                .getResult();
    }

    // 비밀번호 검증
    public static boolean verify(
            String password, String storedHash) {

        if (password == null || storedHash == null
                || !storedHash.startsWith("$argon2id$")) {
            return false;
        }

        Argon2Function function =
            Argon2Function.getInstanceFromHash(storedHash);

        return Password.check(password, storedHash)
                .with(function);
    }
}