package wadiz.admin.dao;

import java.sql.*;
import java.util.*;
import wadiz.common.DBManager;
import wadiz.mail.MailService;

/** Manual settlement approvals only; the legacy AI settlement path is unchanged. */
public class AdminSettlementApprovalDAO {
    public static final int MAX_SELECTION = 20;

    public static class Result {
        public int approved;
        public int skipped;
        public int failed;
    }

    public Result approve(Collection<Integer> productIds, String adminId) {
        Result result = new Result();
        for (int productId : productIds) {
            try {
                if (approveOne(productId, adminId)) result.approved++;
                else result.skipped++;
            } catch (Exception e) {
                e.printStackTrace();
                result.failed++;
            }
        }
        return result;
    }

    private boolean approveOne(int productId, String adminId) throws Exception {
        try (Connection conn = DBManager.getConnection()) {
            conn.setAutoCommit(false);
            try {
                // Lock the project first, matching the funding service's order of access.
                try (PreparedStatement stmt = conn.prepareStatement(
                        "SELECT funding_state FROM wadiz_product WHERE id = ? FOR UPDATE")) {
                    stmt.setInt(1, productId);
                    try (ResultSet rs = stmt.executeQuery()) {
                        if (!rs.next() || !"SUCCESS".equals(rs.getString(1))) {
                            conn.rollback();
                            return false;
                        }
                    }
                }
                boolean hasMeta;
                try (PreparedStatement stmt = conn.prepareStatement(
                        "SELECT COALESCE(status, 'APPROVED'), COALESCE(settle_status, 'READY') "
                        + "FROM wadiz_project_meta WHERE product_id = ? FOR UPDATE")) {
                    stmt.setInt(1, productId);
                    try (ResultSet rs = stmt.executeQuery()) {
                        hasMeta = rs.next();
                        if (hasMeta && (!"APPROVED".equals(rs.getString(1)) || !"READY".equals(rs.getString(2)))) {
                            conn.rollback();
                            return false;
                        }
                    }
                }
                // Revalidate the same payment conditions used by the list and overview.
                boolean paid = false;
                boolean unresolved = false;
                try (PreparedStatement stmt = conn.prepareStatement(
                        "SELECT COALESCE(payment_status, 'SUCCESS') FROM wadiz_orders WHERE product_id = ? FOR UPDATE")) {
                    stmt.setInt(1, productId);
                    try (ResultSet rs = stmt.executeQuery()) {
                        while (rs.next()) {
                            String state = rs.getString(1);
                            if ("SUCCESS".equals(state)) paid = true;
                            if (Arrays.asList("PENDING", "PROCESSING", "UNKNOWN", "SCHEDULED", "READY").contains(state))
                                unresolved = true;
                        }
                    }
                }
                if (!paid || unresolved) {
                    conn.rollback();
                    return false;
                }
                String sql = hasMeta
                        ? "UPDATE wadiz_project_meta SET settle_status = 'SETTLED', settled_at = NOW() "
                          + "WHERE product_id = ? AND COALESCE(status, 'APPROVED') = 'APPROVED' "
                          + "AND COALESCE(settle_status, 'READY') = 'READY'"
                        : "INSERT INTO wadiz_project_meta (product_id, maker_id, status, settle_status, settled_at) "
                          + "VALUES (?, 'admin', 'APPROVED', 'SETTLED', NOW())";
                try (PreparedStatement stmt = conn.prepareStatement(sql)) {
                    stmt.setInt(1, productId);
                    if (stmt.executeUpdate() != 1) {
                        conn.rollback();
                        return false;
                    }
                }
                try (PreparedStatement stmt = conn.prepareStatement(
                        "INSERT INTO wadiz_admin_audit_log (admin_id, action_type, target_type, target_id, detail) "
                        + "VALUES (?, 'SETTLE_APPROVE', 'PROJECT', ?, ?)")) {
                    stmt.setString(1, adminId);
                    stmt.setString(2, String.valueOf(productId));
                    stmt.setString(3, "메이커 80% 정산 승인 완료");
                    stmt.executeUpdate();
                }
                conn.commit();
                MailService.settlementComplete(productId);
                return true;
            } catch (SQLException | RuntimeException e) {
                conn.rollback();
                throw e;
            }
        }
    }
}
