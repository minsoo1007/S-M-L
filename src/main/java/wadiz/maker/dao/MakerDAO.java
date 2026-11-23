package wadiz.maker.dao;

import java.sql.*;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.*;
import wadiz.common.DBManager;
import wadiz.product.dto.ProductDTO;

public class MakerDAO {
	// 기존 9개 인자 호환용 오버로딩 (기본 개당 가격 25,000원 적용)
	public void createProject(String makerId, String makerName, String title, String category, String productType,
			int remainingDay, long targetAmount, String coreMessage, String thumbnailUrl) {
		createProject(makerId, makerName, title, category, productType,
				remainingDay, targetAmount, 25000, coreMessage, thumbnailUrl);
	}

	// 8. 판매자 신규 프로젝트 등록 (개당 가격 price 저장 + 파일 업로드 대용량 이미지 컬럼 자동 확장)
	public void createProject(String makerId, String makerName, String title, String category, String productType,
			int remainingDay, long targetAmount, int price, String coreMessage, String thumbnailUrl) {
		int newId = 900000 + (int) (Math.random() * 99999);
		int validPrice = price > 0 ? price : 25000;
		String prodSql = "INSERT INTO wadiz_product "
		        + "(id, title, category, maker, total_amount, achievement_rate, "
		        + "supporters, remaining_day, funding_end_at, funding_state, "
		        + "product_type, price, core_message, thumbnail_url) "
		        + "VALUES (?, ?, ?, ?, 0, 0, 0, ?, "
		        + "DATE_ADD(DATE_ADD(UTC_TIMESTAMP(), INTERVAL 9 HOUR), INTERVAL ? DAY), "
		        + "'OPEN', ?, ?, ?, ?)";
		String metaSql = "INSERT INTO wadiz_project_meta (product_id, maker_id, target_amount, status) VALUES (?, ?, ?, 'PENDING')";
		try (Connection conn = DBManager.getConnection()) {
			// PC 파일 업로드(Base64 데이터)도 잘리지 않고 저장되도록 thumbnail_url 컬럼을 LONGTEXT로 자동 확장
			try (Statement stmt = conn.createStatement()) {
				stmt.executeUpdate("ALTER TABLE wadiz_product MODIFY COLUMN thumbnail_url LONGTEXT");
			} catch (Exception ignored) {
			}

			try (PreparedStatement pstmt = conn.prepareStatement(prodSql)) {
				pstmt.setInt(1, newId);
				pstmt.setString(2, title);
				pstmt.setString(3, category);
				pstmt.setString(4, makerName);
				pstmt.setInt(5, remainingDay);       // remaining_day 저장
				pstmt.setInt(6, remainingDay);       // funding_end_at 계산에 사용할 일수
				pstmt.setString(7, productType);
				pstmt.setInt(8, validPrice);         // 개당 가격 저장
				pstmt.setString(9, coreMessage);
				pstmt.setString(10, thumbnailUrl);
				pstmt.executeUpdate();
			}
			try (PreparedStatement pstmt2 = conn.prepareStatement(metaSql)) {
				pstmt2.setInt(1, newId);
				pstmt2.setString(2, makerId);
				pstmt2.setLong(3, targetAmount);
				pstmt2.executeUpdate();
			}
		} catch (Exception e) {
			e.printStackTrace();
		}
	}


    // 9. 판매자 내 프로젝트 목록 조회 (취소된 CANCELED 프로젝트도 기록 확인용으로 포함)
    public List<ProductDTO> getMakerProjects(String makerId, String makerName) {
        List<ProductDTO> list = new ArrayList<ProductDTO>();
        String sql = "SELECT p.*, COALESCE(m.status, 'APPROVED') AS status, COALESCE(m.target_amount, 1000000) AS target_amount "
                   + "FROM wadiz_product p LEFT JOIN wadiz_project_meta m ON p.id = m.product_id "
                   + "WHERE m.maker_id = ? OR p.maker = ? "
                   + "ORDER BY FIELD(COALESCE(m.status, 'APPROVED'), 'EDIT_ALLOWED', 'EDIT_REQ', 'CANCEL_REQ', 'PENDING', 'APPROVED', 'REJECTED', 'CANCELED'), p.id DESC";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureProjectChangeSchema(conn);
            try (PreparedStatement pstmt = conn.prepareStatement(sql)) {
                pstmt.setString(1, makerId);
                pstmt.setString(2, makerName);
                try (ResultSet rs = pstmt.executeQuery()) {
                    while (rs.next()) {
                        list.add(DBManager.mapRow(rs));
                    }
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return list;
    }

    // 마이페이지 표시용 메타 정보 맵 (productId -> [0]endDate, [1]changeReason, [2]updatedAt)
    public Map<Integer, String[]> getMakerProjectMetaMap(String makerId, String makerName) {
        Map<Integer, String[]> map = new HashMap<Integer, String[]>();
        String sql = "SELECT m.product_id, "
                   + "COALESCE(DATE_FORMAT(m.end_date, '%Y-%m-%d'), DATE_FORMAT(DATE_ADD(CURDATE(), INTERVAL GREATEST(p.remaining_day, 0) DAY), '%Y-%m-%d')) AS end_dt, "
                   + "COALESCE(m.change_reason, '') AS chg_reason, "
                   + "COALESCE(DATE_FORMAT(m.updated_at, '%Y-%m-%d %H:%i'), '-') AS upd_dt "
                   + "FROM wadiz_project_meta m JOIN wadiz_product p ON m.product_id = p.id "
                   + "WHERE m.maker_id = ? OR p.maker = ?";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureProjectChangeSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setString(1, makerId);
                ps.setString(2, makerName);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        map.put(rs.getInt("product_id"), new String[] {
                            rs.getString("end_dt"),
                            rs.getString("chg_reason"),
                            rs.getString("upd_dt")
                        });
                    }
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return map;
    }

    // [기존 호환 오버로딩] 취소 신청
    public boolean requestCancelProject(int productId, String makerId) {
        return requestCancelProject(productId, makerId, makerId, "판매자 프로젝트 취소 요청");
    }

    // 취소 신청 (사유 저장 + DB 이력 기록)
    public boolean requestCancelProject(int productId, String makerId, String makerName, String reason) {
        String note = (reason != null && !reason.trim().isEmpty()) ? reason.trim() : "판매자 프로젝트 취소 요청";
        String sql = "UPDATE wadiz_project_meta m "
                   + "JOIN wadiz_product p ON m.product_id = p.id "
                   + "SET m.status = 'CANCEL_REQ', m.change_reason = ?, m.updated_at = NOW() "
                   + "WHERE m.product_id = ? AND (m.maker_id = ? OR p.maker = ?) AND p.remaining_day > 0 "
                   + "AND COALESCE(m.status, 'APPROVED') <> 'CANCELED'";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureProjectChangeSchema(conn);
            try (PreparedStatement pstmt = conn.prepareStatement(sql)) {
                pstmt.setString(1, note);
                pstmt.setInt(2, productId);
                pstmt.setString(3, makerId);
                pstmt.setString(4, makerName != null ? makerName : makerId);
                if (pstmt.executeUpdate() > 0) {
                    insertSnapshotHistory(conn, productId, "CANCEL_REQ", makerId, note);
                    return true;
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return false;
    }

    // [기존 호환 오버로딩] 수정 신청
    public boolean requestEditProject(int productId, String makerId, String newTitle, String newCoreMessage) {
        return requestEditPermission(productId, makerId, makerId, "수정 신청: " + (newTitle != null ? newTitle : ""));
    }

    // 수정 권한 신청 (원본 데이터는 유지하고 관리자 승인 대기 EDIT_REQ 상태로 전환 + 이력 기록)
    public boolean requestEditPermission(int productId, String makerId, String makerName, String reason) {
        String note = (reason != null && !reason.trim().isEmpty()) ? reason.trim() : "프로젝트 정보(금액·기간·내용) 수정 권한 요청";
        String sql = "UPDATE wadiz_project_meta m "
                   + "JOIN wadiz_product p ON m.product_id = p.id "
                   + "SET m.status = 'EDIT_REQ', m.change_reason = ?, m.updated_at = NOW() "
                   + "WHERE m.product_id = ? AND (m.maker_id = ? OR p.maker = ?) AND p.remaining_day > 0 "
                   + "AND COALESCE(m.status, 'APPROVED') NOT IN ('CANCELED', 'CANCEL_REQ')";
        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureProjectChangeSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setString(1, note);
                ps.setInt(2, productId);
                ps.setString(3, makerId);
                ps.setString(4, makerName != null ? makerName : makerId);
                if (ps.executeUpdate() > 0) {
                    insertSnapshotHistory(conn, productId, "EDIT_REQ", makerId, note);
                    return true;
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return false;
    }

    // [핵심] 관리자가 수정 권한(EDIT_ALLOWED)을 승인한 프로젝트의 실제 수정 반영
    // 제목, 핵심스토리, 목표금액, 펀딩금액, 종료일(end_date), 남은기간(remaining_day), 달성률(achievement_rate) 동시 업데이트 + 변경 전/후 DB 이력 저장
    public boolean applyApprovedProjectEdit(
            int productId, String makerId, String makerName,
            String newTitle, String newCoreMessage,
            long newTargetAmount, long newTotalAmount,
            String newEndDateStr, int inputRemainingDay) {

        try (Connection conn = DBManager.getConnection()) {
            DBManager.ensureProjectChangeSchema(conn);

            // 1. 기존 값 및 수정 권한(EDIT_ALLOWED) 확인
            String selSql = "SELECT p.title, p.total_amount, p.remaining_day, "
                          + "COALESCE(m.target_amount, 1000000) AS target_amt, "
                          + "COALESCE(m.status, 'APPROVED') AS st, "
                          + "COALESCE(DATE_FORMAT(m.end_date, '%Y-%m-%d'), DATE_FORMAT(DATE_ADD(CURDATE(), INTERVAL GREATEST(p.remaining_day, 0) DAY), '%Y-%m-%d')) AS prev_end "
                          + "FROM wadiz_product p JOIN wadiz_project_meta m ON p.id = m.product_id "
                          + "WHERE p.id = ? AND (m.maker_id = ? OR p.maker = ?)";

            String prevTitle = "";
            long prevTarget = 0L;
            long prevTotal = 0L;
            int prevRemDay = 0;
            String prevEndDate = "";
            String curStatus = "";

            try (PreparedStatement ps = conn.prepareStatement(selSql)) {
                ps.setInt(1, productId);
                ps.setString(2, makerId);
                ps.setString(3, makerName != null ? makerName : makerId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) return false;
                    prevTitle = rs.getString("title");
                    prevTotal = rs.getLong("total_amount");
                    prevRemDay = rs.getInt("remaining_day");
                    prevTarget = rs.getLong("target_amt");
                    curStatus = rs.getString("st");
                    prevEndDate = rs.getString("prev_end");
                }
            }

            if (!"EDIT_ALLOWED".equalsIgnoreCase(curStatus)) {
                return false; // 관리자 수정 권한 승인을 받은 경우에만 수정 가능
            }

            // 2. 종료일과 남은 기간 동기화 계산
            LocalDate today = LocalDate.now();
            LocalDate finalEndDate;
            int finalRemainingDay;

            if (newEndDateStr != null && !newEndDateStr.trim().isEmpty()) {
                finalEndDate = LocalDate.parse(newEndDateStr.trim());
                long diff = ChronoUnit.DAYS.between(today, finalEndDate);
                finalRemainingDay = (int) Math.max(0, diff);
            } else {
                finalRemainingDay = Math.max(0, inputRemainingDay);
                finalEndDate = today.plusDays(finalRemainingDay);
            }

            // 3. 목표 금액 · 펀딩 금액 · 달성률 동시 계산
            long finalTarget = newTargetAmount > 0 ? newTargetAmount : prevTarget;
            long finalTotal = newTotalAmount >= 0 ? newTotalAmount : prevTotal;
            int newRate = finalTarget > 0 ? (int) Math.round((finalTotal * 100.0) / finalTarget) : 0;

            // 4. wadiz_product 업데이트 (제목, 핵심스토리, 펀딩금액, 달성률, 남은기간)
            String updProd = "UPDATE wadiz_product SET title = ?, core_message = ?, total_amount = ?, achievement_rate = ?, remaining_day = ? WHERE id = ?";
            try (PreparedStatement ps1 = conn.prepareStatement(updProd)) {
                ps1.setString(1, newTitle);
                ps1.setString(2, newCoreMessage);
                ps1.setLong(3, finalTotal);
                ps1.setInt(4, newRate);
                ps1.setInt(5, finalRemainingDay);
                ps1.setInt(6, productId);
                ps1.executeUpdate();
            }

            // (혹시 wadiz_product에 target_amount 컬럼이 별도 존재할 경우 동시 동기화)
            try (PreparedStatement psOpt = conn.prepareStatement("UPDATE wadiz_product SET target_amount = ? WHERE id = ?")) {
                psOpt.setLong(1, finalTarget);
                psOpt.setInt(2, productId);
                psOpt.executeUpdate();
            } catch (Exception ignored) {}

            // 5. wadiz_project_meta 업데이트 (목표금액, 종료일, 상태 APPROVED 복귀, 수정일시)
            String updMeta = "UPDATE wadiz_project_meta SET target_amount = ?, end_date = ?, status = 'APPROVED', change_reason = '', updated_at = NOW() WHERE product_id = ?";
            try (PreparedStatement ps2 = conn.prepareStatement(updMeta)) {
                ps2.setLong(1, finalTarget);
                ps2.setDate(2, java.sql.Date.valueOf(finalEndDate));
                ps2.setInt(3, productId);
                ps2.executeUpdate();
            }

            // 6. 변경 전/후 상세 이력 DB 기록 (wadiz_project_history)
            String histSql = "INSERT INTO wadiz_project_history "
                           + "(product_id, action_type, actor_id, prev_title, new_title, "
                           + "prev_target_amount, new_target_amount, prev_total_amount, new_total_amount, "
                           + "prev_remaining_day, new_remaining_day, prev_end_date, new_end_date, note) "
                           + "VALUES (?, 'EDIT_APPLIED', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)";
            try (PreparedStatement ps3 = conn.prepareStatement(histSql)) {
                ps3.setInt(1, productId);
                ps3.setString(2, makerId);
                ps3.setString(3, prevTitle);
                ps3.setString(4, newTitle);
                ps3.setLong(5, prevTarget);
                ps3.setLong(6, finalTarget);
                ps3.setLong(7, prevTotal);
                ps3.setLong(8, finalTotal);
                ps3.setInt(9, prevRemDay);
                ps3.setInt(10, finalRemainingDay);
                ps3.setString(11, prevEndDate);
                ps3.setString(12, finalEndDate.toString());
                ps3.setString(13, "판매자 수정 완료 (금액·종료일 동시 반영, 달성률 " + newRate + "%)");
                ps3.executeUpdate();
            }

            return true;
        } catch (Exception e) {
            e.printStackTrace();
            return false;
        }
    }

    private void insertSnapshotHistory(Connection conn, int productId, String actionType, String actorId, String note) {
        String sel = "SELECT p.title, p.total_amount, p.remaining_day, COALESCE(m.target_amount, 1000000) AS target_amt, "
                   + "COALESCE(DATE_FORMAT(m.end_date, '%Y-%m-%d'), DATE_FORMAT(DATE_ADD(CURDATE(), INTERVAL GREATEST(p.remaining_day, 0) DAY), '%Y-%m-%d')) AS end_dt "
                   + "FROM wadiz_product p LEFT JOIN wadiz_project_meta m ON p.id = m.product_id WHERE p.id = ?";
        String ins = "INSERT INTO wadiz_project_history "
                   + "(product_id, action_type, actor_id, prev_title, new_title, "
                   + "prev_target_amount, new_target_amount, prev_total_amount, new_total_amount, "
                   + "prev_remaining_day, new_remaining_day, prev_end_date, new_end_date, note) "
                   + "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)";
        try (PreparedStatement ps = conn.prepareStatement(sel)) {
            ps.setInt(1, productId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    try (PreparedStatement pi = conn.prepareStatement(ins)) {
                        pi.setInt(1, productId);
                        pi.setString(2, actionType);
                        pi.setString(3, actorId);
                        pi.setString(4, rs.getString("title"));
                        pi.setString(5, rs.getString("title"));
                        pi.setLong(6, rs.getLong("target_amt"));
                        pi.setLong(7, rs.getLong("target_amt"));
                        pi.setLong(8, rs.getLong("total_amount"));
                        pi.setLong(9, rs.getLong("total_amount"));
                        pi.setInt(10, rs.getInt("remaining_day"));
                        pi.setInt(11, rs.getInt("remaining_day"));
                        pi.setString(12, rs.getString("end_dt"));
                        pi.setString(13, rs.getString("end_dt"));
                        pi.setString(14, note);
                        pi.executeUpdate();
                    }
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }
}