package wadiz.order.payment;

import java.util.Map;
import java.util.UUID;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpSession;

public final class FundingWeb {
    private FundingWeb() {}
    public static String user(HttpSession s) {
        if (s == null) return null;
        Object id = s.getAttribute("user_id");
        if (id == null && s.getAttribute("loginUser") instanceof Map) {
            Map<?, ?> m = (Map<?, ?>) s.getAttribute("loginUser");
            id = m.get("userId");
            if (id == null) id = m.get("id");
        }
        return id == null || id.toString().trim().isEmpty() ? null : id.toString();
    }
    public static String csrf(HttpSession s) {
        synchronized (s) {
            if (s.getAttribute("fundingCsrf") == null)
                s.setAttribute("fundingCsrf", UUID.randomUUID().toString());
            return (String) s.getAttribute("fundingCsrf");
        }
    }
    public static boolean validCsrf(HttpServletRequest r) {
        HttpSession s = r.getSession(false);
        return s != null && s.getAttribute("fundingCsrf") != null
                && s.getAttribute("fundingCsrf").equals(r.getParameter("csrf"));
    }
    public static String html(Object v) {
        return v == null ? "" : v.toString().replace("&", "&amp;")
                .replace("<", "&lt;").replace(">", "&gt;")
                .replace("\"", "&quot;").replace("'", "&#39;");
    }
    public static String status(String s) {
        if ("PENDING".equals(s)) return "결제 예약 · 아직 결제되지 않음";
        if ("SUCCESS".equals(s)) return "결제 완료";
        if ("PROCESSING".equals(s)) return "결제 처리 중";
        if ("UNKNOWN".equals(s)) return "결제 결과 확인 중";
        if ("FAIL".equals(s)) return "결제 실패";
        if ("FUNDING_FAILED".equals(s)) return "펀딩 실패 · 결제하지 않음";
        if ("REFUNDED".equals(s)) return "환불 완료";
        if ("CANCELED".equals(s)) return "신청 취소";
        return "상태 확인 필요";
    }
    
    public static String composeReason(String category, String detail) {
        String cat = category == null ? "" : category.trim();
        String det = detail == null ? "" : detail.trim();
        if (!cat.isEmpty() && !det.isEmpty()) return "[" + cat + "] " + det;
        if (!cat.isEmpty()) return "[" + cat + "]";
        return det;
    }

    public static String[] parseReason(String rawReason) {
        String raw = rawReason == null ? "" : rawReason.trim();
        if (raw.startsWith("[")) {
            int close = raw.indexOf(']');
            if (close > 1) {
                return new String[] { raw.substring(1, close).trim(), raw.substring(close + 1).trim() };
            }
        }
        return new String[] { raw.isEmpty() ? "기록 없음" : "일반 사유", raw };
    }

    public static String refundTypeLabel(String refundType) {
        if (refundType == null || refundType.trim().isEmpty()) return "기록 없음";
        String t = refundType.trim().toUpperCase();
        if ("CHANGE_OF_MIND".equals(t)) return "구매자 요청 (단순 변심)";
        if ("SELLER_FAULT".equals(t))   return "구매자 요청 (판매자 귀책)";
        if ("MAKER_DIRECT".equals(t))   return "판매자(메이커) 직권 환불";
        if ("PROJECT_CANCEL".equals(t)) return "프로젝트 취소 일괄 환불";
        if ("ADMIN_ANOMALY".equals(t))  return "관리자 직권 환불 (이상 거래 감지)";
        if ("USER".equals(t))           return "구매자 요청 환불";
        return refundType;
    }
}
