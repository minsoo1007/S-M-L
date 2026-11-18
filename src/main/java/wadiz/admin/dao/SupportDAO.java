package wadiz.admin.dao;

import java.sql.*;
import java.util.*;
import wadiz.common.DBManager;
import wadiz.product.dto.ProductDTO;

public class SupportDAO {
// 문의글 목록 조회 (카테고리 필터 및 검색어 지원)
// 인덱스: [0]qnaId, [1]category, [2]userId, [3]userName, [4]title, [5]content, [6]isSecret, [7]answer, [8]status, [9]createdAt, [10]answeredAt
public List<String[]> getQnaList(String categoryFilter, String keyword) {
    List<String[]> list = new ArrayList<String[]>();
    StringBuilder sql = new StringBuilder(
        "SELECT qna_id, category, user_id, user_name, title, content, COALESCE(is_secret, 0) AS is_sec, " +
        "answer, COALESCE(status, 'WAITING') AS st, DATE_FORMAT(created_at, '%Y-%m-%d %H:%i') AS c_dt, " +
        "DATE_FORMAT(answered_at, '%Y-%m-%d %H:%i') AS a_dt FROM wadiz_qna WHERE 1=1 "
    );

    if (categoryFilter != null && !categoryFilter.isEmpty() && !"ALL".equals(categoryFilter)) {
        sql.append(" AND category = ? ");
    }
    if (keyword != null && !keyword.trim().isEmpty()) {
        sql.append(" AND (title LIKE ? OR content LIKE ? OR user_name LIKE ?) ");
    }
    sql.append(" ORDER BY qna_id DESC LIMIT 100");

    try (Connection conn = DBManager.getConnection()) {
        DBManager.ensureQnaTable(conn);
        try (PreparedStatement pstmt = conn.prepareStatement(sql.toString())) {
            int idx = 1;
            if (categoryFilter != null && !categoryFilter.isEmpty() && !"ALL".equals(categoryFilter)) {
                pstmt.setString(idx++, categoryFilter);
            }
            if (keyword != null && !keyword.trim().isEmpty()) {
                String kw = "%" + keyword.trim() + "%";
                pstmt.setString(idx++, kw);
                pstmt.setString(idx++, kw);
                pstmt.setString(idx++, kw);
            }
            try (ResultSet rs = pstmt.executeQuery()) {
                while (rs.next()) {
                    String[] row = new String[11];
                    row[0] = String.valueOf(rs.getInt("qna_id"));
                    row[1] = rs.getString("category");
                    row[2] = rs.getString("user_id");
                    row[3] = rs.getString("user_name");
                    row[4] = rs.getString("title");
                    row[5] = rs.getString("content");
                    row[6] = String.valueOf(rs.getInt("is_sec"));
                    row[7] = rs.getString("answer") != null ? rs.getString("answer") : "";
                    row[8] = rs.getString("st");
                    row[9] = rs.getString("c_dt");
                    row[10] = rs.getString("a_dt") != null ? rs.getString("a_dt") : "";
                    list.add(row);
                }
            }
        }
    } catch (Exception e) {
        e.printStackTrace();
    }
    return list;
}

// 신규 문의글 등록
public void insertQna(String category, String userId, String userName, String title, String content, int isSecret) {
    String sql = "INSERT INTO wadiz_qna (category, user_id, user_name, title, content, is_secret, status) VALUES (?, ?, ?, ?, ?, ?, 'WAITING')";
    try (Connection conn = DBManager.getConnection()) {
        DBManager.ensureQnaTable(conn);
        try (PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, category);
            pstmt.setString(2, userId);
            pstmt.setString(3, userName);
            pstmt.setString(4, title);
            pstmt.setString(5, content);
            pstmt.setInt(6, isSecret);
            pstmt.executeUpdate();
        }
    } catch (Exception e) {
        e.printStackTrace();
    }
}

// 관리자 공식 답변 등록 및 상태 ANSWERED 변경
public void answerQna(int qnaId, String answerContent) {
    String sql = "UPDATE wadiz_qna SET answer = ?, status = 'ANSWERED', answered_at = NOW() WHERE qna_id = ?";
    try (Connection conn = DBManager.getConnection()) {
        DBManager.ensureQnaTable(conn);
        try (PreparedStatement pstmt = conn.prepareStatement(sql)) {
            pstmt.setString(1, answerContent);
            pstmt.setInt(2, qnaId);
            pstmt.executeUpdate();
        }
    } catch (Exception e) {
        e.printStackTrace();
    }
}

// 문의글 삭제 (본인 또는 관리자)
public void deleteQna(int qnaId, String userId, boolean isAdmin) {
    String sql = isAdmin 
        ? "DELETE FROM wadiz_qna WHERE qna_id = ?" 
        : "DELETE FROM wadiz_qna WHERE qna_id = ? AND user_id = ?";
    try (Connection conn = DBManager.getConnection();
         PreparedStatement pstmt = conn.prepareStatement(sql)) {
        pstmt.setInt(1, qnaId);
        if (!isAdmin) {
            pstmt.setString(2, userId);
        }
        pstmt.executeUpdate();
    } catch (Exception e) {
        e.printStackTrace();
    }
}


}
