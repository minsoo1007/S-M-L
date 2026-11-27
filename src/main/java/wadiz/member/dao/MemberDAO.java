package wadiz.member.dao;

import java.sql.*;
import java.util.*;
import wadiz.common.DBManager;
import wadiz.product.dto.ProductDTO;
import wadiz.security.PasswordUtil;

public class MemberDAO {
	// 5. 로그인 인증 (탈퇴 회원 차단)
    public Map<String, String> login(String userId, String password) {
    	String sql = "SELECT user_id, name, role, password, "
    	        + "COALESCE(user_status, 'ACTIVE') AS user_status "
    	        + "FROM wadiz_user WHERE user_id = ?";
        try (Connection conn = DBManager.getConnection()) {
            ensureWithdrawSchema(conn);
            try (PreparedStatement pstmt = conn.prepareStatement(sql)) {
                pstmt.setString(1, userId);
                try (ResultSet rs = pstmt.executeQuery()) {
                    if (rs.next()) {
                        if ("WITHDRAWN".equalsIgnoreCase(rs.getString("user_status"))) {
                            return null;
                        }
                        String storedHash = rs.getString("password");
                        if (storedHash == null || !storedHash.startsWith("$argon2id$")) {
                            return null;
                        }
                        if (!PasswordUtil.verify(password, storedHash)) {
                            return null;
                        }
                        Map<String, String> user = new HashMap<String, String>();
                        user.put("userId", rs.getString("user_id"));
                        user.put("id", rs.getString("user_id"));
                        user.put("name", rs.getString("name"));
                        user.put("role", rs.getString("role"));
                        return user;
                    }
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return null;
    }

    // 6. 마이페이지 펀딩 내역 조회
    public List<String[]> getOrdersByUser(String userId) {
        List<String[]> list = new ArrayList<String[]>();
        String sql = "SELECT o.order_id, o.product_id, o.reward_name, o.amount, o.funded_at, p.title, p.maker, p.thumbnail_url "
                   + "FROM wadiz_orders o JOIN wadiz_product p ON o.product_id = p.id "
                   + "WHERE o.user_id = ? ORDER BY o.order_id DESC";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, userId);
            try (ResultSet rs = pstmt.executeQuery()) {
                while (rs.next()) {
                    String[] row = new String[8];
                    row[0] = String.valueOf(rs.getInt("order_id"));
                    row[1] = String.valueOf(rs.getInt("product_id"));
                    row[2] = rs.getString("reward_name");
                    row[3] = String.valueOf(rs.getLong("amount"));
                    row[4] = String.valueOf(rs.getTimestamp("funded_at"));
                    row[5] = rs.getString("title");
                    row[6] = rs.getString("maker");
                    row[7] = rs.getString("thumbnail_url");
                    list.add(row);
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    // =========================================================================
    // [확장 기능] 12. 회원 기본 배송지 정보 조회 & 상세 주문서 결제 처리
    // =========================================================================
    public Map<String, String> getUserDetail(String userId) {
        String sql = "SELECT * FROM wadiz_user WHERE user_id = ?";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, userId);
            try (ResultSet rs = pstmt.executeQuery()) {
                if (rs.next()) {
                    Map<String, String> map = new HashMap<String, String>();
                    map.put("userId", rs.getString("user_id"));
                    map.put("name", rs.getString("name"));
                    map.put("email", rs.getString("email"));
                    map.put("phone", rs.getString("phone"));
                    map.put("address", rs.getString("address"));
                    return map;
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return null;
    }

    // 신규 회원가입 처리 (wadiz_user 테이블 INSERT)
    public boolean joinUser(String userId, String password, String name, String email, String phone, String address, String role) {
        String sql = "INSERT INTO wadiz_user (user_id, password, name, email, phone, address, role) VALUES (?, ?, ?, ?, ?, ?, ?)";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, userId);
            pstmt.setString(2, PasswordUtil.hash(password));
            pstmt.setString(3, name);
            pstmt.setString(4, email != null && !email.isEmpty() ? email : "user@wadiz.kr");
            pstmt.setString(5, phone != null && !phone.isEmpty() ? phone : "010-0000-0000");
            pstmt.setString(6, address != null && !address.isEmpty() ? address : "서울특별시 성동구");
            pstmt.setString(7, role != null && !role.isEmpty() ? role : "SUPPORTER");
            return pstmt.executeUpdate() > 0;
        } catch (Exception e) {
            e.printStackTrace();
            return false;
        }
    }
    
    // 아이디 찾기 (wadiz_user 테이블 기준)
    public String findUserId(String name, String phone) {
        String foundId = null;
        String sql = "SELECT user_id FROM wadiz_user WHERE name = ? "
        		+ "AND phone = ? AND COALESCE(user_status, 'ACTIVE') != 'WITHDRAWN'";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, name);
            pstmt.setString(2, phone);
            try (ResultSet rs = pstmt.executeQuery()) {
                if (rs.next()) {
                    foundId = rs.getString("user_id");
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return foundId;
    }

    // 비밀번호 찾기 (wadiz_user 테이블 기준)
    public String findUserPw(String userId, String name, String phone) {
        String foundPw = null;
        String sql = "SELECT password FROM wadiz_user WHERE user_id = ? AND name = ? AND phone = ?";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, userId);
            pstmt.setString(2, name);
            pstmt.setString(3, phone);
            try (ResultSet rs = pstmt.executeQuery()) {
                if (rs.next()) {
                    foundPw = rs.getString("password");
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return foundPw;
    }
    
    public String findPasswordResetEmail(String userId, String name, String phone) {
        String sql = "SELECT email FROM wadiz_user "
                + "WHERE user_id = ? AND name = ? AND phone = ? "
                + "AND UPPER(COALESCE(user_status, 'ACTIVE')) <> 'WITHDRAWN'";

        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, userId);
            pstmt.setString(2, name);
            pstmt.setString(3, phone);

            try (ResultSet rs = pstmt.executeQuery()) {
                if (rs.next()) {
                    String email = rs.getString("email");
                    if (email != null && !email.isBlank()) {
                        return email.trim();
                    }
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return null;
    }
    
    public boolean resetPassword(String userId, String registeredEmail, String newPassword) {
        if (newPassword == null || newPassword.isBlank()) {
            return false;
        }

        String sql = "UPDATE wadiz_user SET password = ? "
                + "WHERE user_id = ? AND TRIM(email) = ? "
                + "AND UPPER(COALESCE(user_status, 'ACTIVE')) <> 'WITHDRAWN'";

        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, PasswordUtil.hash(newPassword));
            pstmt.setString(2, userId);
            pstmt.setString(3, registeredEmail);

            return pstmt.executeUpdate() == 1;
        } catch (Exception e) {
            e.printStackTrace();
            return false;
        }
    }
    
    // [마이페이지 확장 2] 회원 개인정보 수정
    public boolean updateUserInfo(String userId, String name, String email, String phone, String address, String newPassword) {
        boolean changePw = (newPassword != null && !newPassword.trim().isEmpty());
        String sql = changePw 
            ? "UPDATE wadiz_user SET name = ?, email = ?, phone = ?, address = ?, password = ? WHERE user_id = ?"
            : "UPDATE wadiz_user SET name = ?, email = ?, phone = ?, address = ? WHERE user_id = ?";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, name);
            pstmt.setString(2, email);
            pstmt.setString(3, phone);
            pstmt.setString(4, address);
            if (changePw) {
                pstmt.setString(5, PasswordUtil.hash(newPassword.trim()));
                pstmt.setString(6, userId);
            } else {
                pstmt.setString(5, userId);
            }
            return pstmt.executeUpdate() > 0;
        } catch (Exception e) {
            e.printStackTrace();
            return false;
        }
    }
    
    // [보완 1] 회원가입 아이디 중복 확인
    public boolean checkUserIdExists(String userId) {
        String sql = "SELECT 1 FROM wadiz_user WHERE user_id = ?";
        try (Connection conn = DBManager.getConnection();
             PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, userId);
            try (ResultSet rs = pstmt.executeQuery()) {
                return rs.next();
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return false;
    }

 // [소셜 로그인 연동] 카카오 / 네이버 / 구글 계정 자동 가입 및 로그인 처리 (탈퇴 계정 차단)
    public Map<String, String> socialLoginOrJoin(String provider, String socialEmail, String nickname) {
        String prefix = provider.toLowerCase();
        String idPart = (socialEmail != null && socialEmail.contains("@"))
                      ? socialEmail.split("@")[0].replaceAll("[^a-zA-Z0-9]", "")
                      : "user";
        String socialUserId = prefix + "_" + idPart;

        String checkSql = "SELECT user_id, name, role, COALESCE(user_status, 'ACTIVE') AS user_status "
                        + "FROM wadiz_user WHERE user_id = ?";
        try (Connection conn = DBManager.getConnection()) {
            ensureWithdrawSchema(conn);
            try (PreparedStatement pstmt = conn.prepareStatement(checkSql)) {
                pstmt.setString(1, socialUserId);
                try (ResultSet rs = pstmt.executeQuery()) {
                    if (rs.next()) {
                        if ("WITHDRAWN".equalsIgnoreCase(rs.getString("user_status"))) {
                            return null;
                        }
                        Map<String, String> user = new HashMap<String, String>();
                        user.put("userId", rs.getString("user_id"));
                        user.put("id", rs.getString("user_id"));
                        user.put("name", rs.getString("name"));
                        user.put("role", rs.getString("role"));
                        return user;
                    }
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }

        String finalName = (nickname != null && !nickname.trim().isEmpty())
                         ? nickname.trim()
                         : provider.toUpperCase() + "서포터";
        String finalEmail = (socialEmail != null && !socialEmail.trim().isEmpty())
                          ? socialEmail.trim()
                          : socialUserId + "@" + prefix + ".com";

        joinUser(socialUserId, "SOCIAL_OAUTH_PW", finalName, finalEmail, "010-0000-0000", "경기도 수원시 영통구 월드컵로", "SUPPORTER");

        Map<String, String> newUser = new HashMap<String, String>();
        newUser.put("userId", socialUserId);
        newUser.put("id", socialUserId);
        newUser.put("name", finalName);
        newUser.put("role", "SUPPORTER");
        return newUser;
    }

 // [수정] 회원 탈퇴 처리 (원인 로그 출력 + null 안전 처리)
    public boolean withdrawUser(String userId, String reason) {
        String selectSql = "SELECT user_id, name, email, phone, address, role FROM wadiz_user WHERE user_id = ?";
        String archiveSql = "INSERT INTO wadiz_withdrawn_user (user_id, name, email, phone, address, role, reason) VALUES (?, ?, ?, ?, ?, ?, ?)";
        String updateSql = "UPDATE wadiz_user SET user_status = 'WITHDRAWN' WHERE user_id = ?";

        System.out.println("[withdrawUser] 탈퇴 시도 userId=" + userId);

        try (Connection conn = DBManager.getConnection()) {
            ensureWithdrawSchema(conn);
            conn.setAutoCommit(false);
            try {
                String name = "", email = "", phone = "", address = "", role = "SUPPORTER";
                try (PreparedStatement ps = conn.prepareStatement(selectSql)) {
                    ps.setString(1, userId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (!rs.next()) {
                            System.out.println("[withdrawUser] 실패: wadiz_user 테이블에 해당 user_id 없음 -> " + userId);
                            conn.rollback();
                            return false;
                        }
                        name = rs.getString("name") != null ? rs.getString("name") : "";
                        email = rs.getString("email") != null ? rs.getString("email") : "";
                        phone = rs.getString("phone") != null ? rs.getString("phone") : "";
                        address = rs.getString("address") != null ? rs.getString("address") : "";
                        role = rs.getString("role") != null ? rs.getString("role") : "SUPPORTER";
                    }
                }

                try (PreparedStatement ps2 = conn.prepareStatement(archiveSql)) {
                    ps2.setString(1, userId);
                    ps2.setString(2, name);
                    ps2.setString(3, email);
                    ps2.setString(4, phone);
                    ps2.setString(5, address);
                    ps2.setString(6, role);
                    ps2.setString(7, (reason != null && !reason.trim().isEmpty()) ? reason.trim() : "사용자 직접 탈퇴");
                    ps2.executeUpdate();
                }

                try (PreparedStatement ps3 = conn.prepareStatement(updateSql)) {
                    ps3.setString(1, userId);
                    int updated = ps3.executeUpdate();
                    System.out.println("[withdrawUser] user_status 변경 건수=" + updated);
                }

                conn.commit();
                System.out.println("[withdrawUser] 탈퇴 성공 userId=" + userId);
                return true;
            } catch (Exception e) {
                conn.rollback();
                System.out.println("[withdrawUser] SQL 예외 발생: " + e.getMessage());
                e.printStackTrace();
                return false;
            }
        } catch (Exception e) {
            System.out.println("[withdrawUser] DB 연결 예외 발생: " + e.getMessage());
            e.printStackTrace();
            return false;
        }
    }

    private static boolean withdrawSchemaChecked = false;

    private void ensureWithdrawSchema(Connection conn) {
        if (withdrawSchemaChecked) return;
        withdrawSchemaChecked = true;
        try (Statement stmt = conn.createStatement()) {
            stmt.executeUpdate("ALTER TABLE wadiz_user ADD COLUMN user_status VARCHAR(20) DEFAULT 'ACTIVE'");
        } catch (Exception ignored) {}

        try (Statement stmt = conn.createStatement()) {
            stmt.executeUpdate(
                "CREATE TABLE IF NOT EXISTS wadiz_withdrawn_user (" +
                "withdraw_id INT AUTO_INCREMENT PRIMARY KEY, " +
                "user_id VARCHAR(50) NOT NULL, " +
                "name VARCHAR(100), " +
                "email VARCHAR(150), " +
                "phone VARCHAR(50), " +
                "address VARCHAR(255), " +
                "role VARCHAR(30), " +
                "reason VARCHAR(500), " +
                "withdrawn_at DATETIME DEFAULT CURRENT_TIMESTAMP)"
            );
        } catch (Exception ignored) {}
    }

}
