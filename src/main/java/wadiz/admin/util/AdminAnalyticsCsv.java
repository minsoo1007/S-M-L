package wadiz.admin.util;

import java.io.PrintWriter;
import java.time.format.DateTimeFormatter;
import java.util.Locale;
import wadiz.admin.dto.AdminPeriodDTO;
import wadiz.admin.dto.AdminProjectPerformanceDTO;

/** 분석 전용 CSV. 공용 주문·정산·회원 다운로드와 분리한다. */
public final class AdminAnalyticsCsv {
    private static final DateTimeFormatter TIME = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");

    private AdminAnalyticsCsv() {}

    public static boolean isSupported(String target) {
        return "daily".equals(target) || "categories".equals(target) || "projects".equals(target);
    }

    public static boolean isAvailable(String target, AdminPeriodDTO period, AdminProjectPerformanceDTO.Report report) {
        if (period == null || !isSupported(target)) return false;
        if ("categories".equals(target)) return period.getCategoryPayments() != null;
        if ("projects".equals(target)) return report != null && report.isAvailable();
        return true;
    }

    public static void write(PrintWriter out, String target, AdminPeriodDTO period, AdminProjectPerformanceDTO.Report report) {
        if (!isAvailable(target, period, report)) throw new IllegalArgumentException("Unavailable analytics report");
        String start = period.getCurrentWindow().getFrom() == null ? "전체 기록" : period.getCurrentWindow().getFrom().format(TIME);
        String end = period.getAggregatedAt();
        out.write('\uFEFF'); // Excel 한글 호환 UTF-8 BOM
        if ("daily".equals(target)) {
            line(out, "조회 시작(KST)", "집계 기준(KST, 미포함)", "일자(KST)", "유효 신청건수", "유효 신청액(원)", "정상 결제건수", "정상 결제액(원)", "조회수", "신규 회원수");
            for (AdminPeriodDTO.Daily row : period.getDaily()) {
                line(out, start, end, row.getDate(), row.getApplicationOrders(), row.getApplicationAmount(), row.getPaymentOrders(), row.getPaymentAmount(), row.getViews(), row.getNewMembers());
            }
        } else if ("categories".equals(target)) {
            line(out, "조회 시작(KST)", "집계 기준(KST, 미포함)", "현재 카테고리", "정상 결제건수", "정상 결제액(원)");
            for (AdminPeriodDTO.CategoryPayment row : period.getCategoryPayments()) {
                line(out, start, end, row.getCategory(), row.getPaymentOrders(), row.getPaymentAmount());
            }
        } else {
            line(out, "조회 시작(KST)", "집계 기준(KST, 미포함)", "검색어", "카테고리 필터", "정렬", "프로젝트ID", "프로젝트명", "카테고리", "조회수", "유효 신청건수", "신청 비율(%)", "정상 결제건수", "정상 결제액(원)", "현재 달성률(%)");
            for (AdminProjectPerformanceDTO row : report.getMatchingRows()) {
                line(out, start, end, report.getKeyword(), report.getCategory(), report.getSort().getLabel(), row.getId(), row.getTitle(), row.getCategory(), row.getViews(), row.getApplications(),
                        row.getApplicationRate() == null ? null : String.format(Locale.ROOT, "%.1f", row.getApplicationRate()), row.getPaymentOrders(), row.getPaymentAmount(), row.getAchievementRate());
            }
        }
        out.flush();
    }

    private static void line(PrintWriter out, Object... cells) {
        for (int i = 0; i < cells.length; i++) {
            if (i > 0) out.print(',');
            Object cell = cells[i];
            String value = cell == null ? "" : cell.toString();
            if (cell instanceof String) {
                // DB 문자열을 엑셀 수식으로 해석하지 않도록 텍스트 셀을 보호한다.
                String trimmed = value.stripLeading();
                if ((!trimmed.isEmpty() && "=+-@".indexOf(trimmed.charAt(0)) >= 0)
                        || (!value.isEmpty() && Character.isISOControl(value.charAt(0)))) value = "'" + value;
                value = value.replace('\r', ' ').replace('\n', ' ');
            }
            out.print('"');
            out.print(value.replace("\"", "\"\""));
            out.print('"');
        }
        out.print("\r\n");
    }
}
