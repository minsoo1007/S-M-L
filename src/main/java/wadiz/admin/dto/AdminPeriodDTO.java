package wadiz.admin.dto;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

/** 분석 기간과 비교 기간, 일별 집계 데이터를 함께 전달한다. */
public class AdminPeriodDTO {
    public enum Range {
        TODAY("today", "오늘", 1), WEEK("7d", "최근 7일", 7), MONTH("30d", "최근 30일", 30), ALL("all", "전체", 0);

        private final String code;
        private final String label;
        private final int days;

        Range(String code, String label, int days) {
            this.code = code;
            this.label = label;
            this.days = days;
        }

        public String getCode() { return code; }
        public String getLabel() { return label; }
        public int getDays() { return days; }

        public static Range fromCode(String code) {
            for (Range range : values()) {
                if (range.code.equals(code)) return range;
            }
            return WEEK;
        }
    }

    public static class Metrics {
        private final long applicationOrders;
        private final long applicationAmount;
        private final long paymentOrders;
        private final long paymentAmount;
        private final long views;
        private final long newMembers;

        public Metrics(long applicationOrders, long applicationAmount, long paymentOrders, long paymentAmount, long views, long newMembers) {
            this.applicationOrders = applicationOrders;
            this.applicationAmount = applicationAmount;
            this.paymentOrders = paymentOrders;
            this.paymentAmount = paymentAmount;
            this.views = views;
            this.newMembers = newMembers;
        }

        public long getApplicationOrders() { return applicationOrders; }
        public long getApplicationAmount() { return applicationAmount; }
        public long getPaymentOrders() { return paymentOrders; }
        public long getPaymentAmount() { return paymentAmount; }
        public long getViews() { return views; }
        public long getNewMembers() { return newMembers; }

        public static Metrics total(List<Daily> rows) {
            long applications = 0, applicationAmount = 0, payments = 0, paymentAmount = 0, views = 0, members = 0;
            for (Daily row : rows) {
                applications += row.getApplicationOrders();
                applicationAmount += row.getApplicationAmount();
                payments += row.getPaymentOrders();
                paymentAmount += row.getPaymentAmount();
                views += row.getViews();
                members += row.getNewMembers();
            }
            return new Metrics(applications, applicationAmount, payments, paymentAmount, views, members);
        }
    }

    public static class Daily extends Metrics {
        private final String date;

        public Daily(LocalDate date, long applicationOrders, long applicationAmount, long paymentOrders, long paymentAmount, long views, long newMembers) {
            super(applicationOrders, applicationAmount, paymentOrders, paymentAmount, views, newMembers);
            this.date = date.toString();
        }

        public String getDate() { return date; }
    }

    public static class CategoryPayment {
        private final String category;
        private final long paymentOrders;
        private final long paymentAmount;

        public CategoryPayment(String category, long paymentOrders, long paymentAmount) {
            this.category = category;
            this.paymentOrders = paymentOrders;
            this.paymentAmount = paymentAmount;
        }

        public String getCategory() { return category; }
        public long getPaymentOrders() { return paymentOrders; }
        public long getPaymentAmount() { return paymentAmount; }
    }

    public static class Window {
        private final LocalDateTime from;
        private final LocalDateTime until;

        private Window(LocalDateTime from, LocalDateTime until) {
            this.from = from;
            this.until = until;
        }

        public static Window current(Range range, LocalDateTime cutoff) {
            LocalDateTime start = range == Range.ALL ? null : cutoff.toLocalDate().minusDays(range.getDays() - 1).atStartOfDay();
            return new Window(start, cutoff);
        }

        public Window previous(Range range) {
            return from == null ? null : new Window(from.minusDays(range.getDays()), until.minusDays(range.getDays()));
        }

        public LocalDateTime getFrom() { return from; }
        public LocalDateTime getUntil() { return until; }

        public String getLabel() {
            DateTimeFormatter format = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");
            return (from == null ? "전체 기록" : from.format(format)) + " ~ " + until.format(format);
        }
    }

    private final Window currentWindow;
    private final Window previousWindow;
    private final Metrics current;
    private final Metrics previous;
    private final List<Daily> daily;
    private final List<CategoryPayment> categoryPayments;
    private final List<AdminProjectPerformanceDTO> projectPerformance;

    public AdminPeriodDTO(Window currentWindow, Window previousWindow, List<Daily> daily, List<Daily> previousDaily) {
        this(currentWindow, previousWindow, daily, previousDaily, null);
    }

    public AdminPeriodDTO(Window currentWindow, Window previousWindow, List<Daily> daily, List<Daily> previousDaily,
            List<CategoryPayment> categoryPayments) {
        this(currentWindow, previousWindow, daily, previousDaily, categoryPayments, null);
    }

    public AdminPeriodDTO(Window currentWindow, Window previousWindow, List<Daily> daily, List<Daily> previousDaily,
            List<CategoryPayment> categoryPayments, List<AdminProjectPerformanceDTO> projectPerformance) {
        this.currentWindow = currentWindow;
        this.previousWindow = previousWindow;
        this.current = Metrics.total(daily);
        this.previous = previousWindow == null ? null : Metrics.total(previousDaily);
        this.daily = Collections.unmodifiableList(new ArrayList<>(daily));
        this.categoryPayments = categoryPayments == null ? null : Collections.unmodifiableList(new ArrayList<>(categoryPayments));
        this.projectPerformance = projectPerformance == null ? null : Collections.unmodifiableList(new ArrayList<>(projectPerformance));
    }

    public Window getCurrentWindow() { return currentWindow; }
    public Window getPreviousWindow() { return previousWindow; }
    public Metrics getCurrent() { return current; }
    public Metrics getPrevious() { return previous; }
    public List<Daily> getDaily() { return daily; }
    public List<CategoryPayment> getCategoryPayments() { return categoryPayments; }
    public List<AdminProjectPerformanceDTO> getProjectPerformance() { return projectPerformance; }
    public String getAggregatedAt() { return currentWindow.getUntil().format(DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss")); }

    /** 이전 값이 0인 경우 증감률은 산출하지 않는다. */
    public static Double changeRate(long current, long previous) {
        return previous == 0 ? null : (current - (double) previous) * 100.0 / previous;
    }
}
