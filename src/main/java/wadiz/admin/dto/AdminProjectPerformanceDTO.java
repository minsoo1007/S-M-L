package wadiz.admin.dto;

import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.List;
import java.util.Locale;
import java.util.TreeSet;

/** 선택 기간의 활동과 현재 프로젝트 달성률을 분리해 제공한다. */
public class AdminProjectPerformanceDTO {
    private final int id;
    private final String title;
    private final String category;
    private final long views;
    private final long applications;
    private final long paymentOrders;
    private final long paymentAmount;
    private final Integer achievementRate;

    public AdminProjectPerformanceDTO(int id, String title, String category, long views, long applications,
            long paymentOrders, long paymentAmount, Integer achievementRate) {
        this.id = id;
        this.title = title == null ? "" : title;
        this.category = category == null || category.trim().isEmpty() ? "미분류" : category;
        this.views = views;
        this.applications = applications;
        this.paymentOrders = paymentOrders;
        this.paymentAmount = paymentAmount;
        this.achievementRate = achievementRate;
    }

    public int getId() { return id; }
    public String getTitle() { return title; }
    public String getCategory() { return category; }
    public long getViews() { return views; }
    public long getApplications() { return applications; }
    public long getPaymentOrders() { return paymentOrders; }
    public long getPaymentAmount() { return paymentAmount; }
    public Integer getAchievementRate() { return achievementRate; }
    public Double getApplicationRate() { return views == 0 ? null : applications * 100.0 / views; }

    public enum Sort {
        PAYMENT("payment", "결제액 높은 순", Comparator.comparingLong(AdminProjectPerformanceDTO::getPaymentAmount)),
        VIEWS("views", "조회수 높은 순", Comparator.comparingLong(AdminProjectPerformanceDTO::getViews)),
        APPLICATIONS("applications", "신청건수 높은 순", Comparator.comparingLong(AdminProjectPerformanceDTO::getApplications));

        private final String code;
        private final String label;
        private final Comparator<AdminProjectPerformanceDTO> comparator;

        Sort(String code, String label, Comparator<AdminProjectPerformanceDTO> comparator) {
            this.code = code;
            this.label = label;
            this.comparator = comparator.reversed().thenComparingInt(AdminProjectPerformanceDTO::getId);
        }

        public String getCode() { return code; }
        public String getLabel() { return label; }
        public static Sort fromCode(String code) {
            for (Sort sort : values()) if (sort.code.equals(code)) return sort;
            return PAYMENT;
        }
    }

    /** 전체 집계에 검색·필터·정렬을 적용한 다음 페이지를 나눈다. */
    public static class Report {
        private static final int PAGE_SIZE = 20;
        private final boolean available;
        private final String keyword;
        private final String category;
        private final Sort sort;
        private final List<String> categories;
        private final List<AdminProjectPerformanceDTO> rows;
        private final List<AdminProjectPerformanceDTO> matchingRows;
        private final int totalCount;
        private final int page;
        private final int pageCount;

        public Report(List<AdminProjectPerformanceDTO> source, String keyword, String category, String sortCode, int requestedPage) {
            this.available = source != null;
            String cleanKeyword = keyword == null ? "" : keyword.trim();
            this.keyword = cleanKeyword.length() > 100 ? cleanKeyword.substring(0, 100) : cleanKeyword;
            this.sort = Sort.fromCode(sortCode);
            List<AdminProjectPerformanceDTO> all = source == null ? Collections.emptyList() : source;
            TreeSet<String> uniqueCategories = new TreeSet<>();
            for (AdminProjectPerformanceDTO row : all) uniqueCategories.add(row.getCategory());
            this.categories = Collections.unmodifiableList(new ArrayList<>(uniqueCategories));
            // 존재하지 않는 카테고리를 전체 조회로 확대하지 않는다(다운로드도 같은 조건 유지).
            this.category = category == null ? "" : category;

            List<AdminProjectPerformanceDTO> matching = new ArrayList<>();
            String needle = this.keyword.toLowerCase(Locale.ROOT);
            for (AdminProjectPerformanceDTO row : all) {
                if (!this.category.isEmpty() && !this.category.equals(row.getCategory())) continue;
                if (!needle.isEmpty() && !row.getTitle().toLowerCase(Locale.ROOT).contains(needle)
                        && !String.valueOf(row.getId()).equals(needle) && !("#" + row.getId()).equals(needle)) continue;
                matching.add(row);
            }
            matching.sort(sort.comparator);
            this.matchingRows = Collections.unmodifiableList(matching);
            this.totalCount = matching.size();
            this.pageCount = Math.max(1, (int) ((totalCount + (long) PAGE_SIZE - 1) / PAGE_SIZE));
            this.page = Math.max(1, Math.min(requestedPage, pageCount));
            int start = (page - 1) * PAGE_SIZE;
            this.rows = Collections.unmodifiableList(new ArrayList<>(matching.subList(start, (int) Math.min((long) start + PAGE_SIZE, totalCount))));
        }

        public boolean isAvailable() { return available; }
        public String getKeyword() { return keyword; }
        public String getCategory() { return category; }
        public Sort getSort() { return sort; }
        public List<String> getCategories() { return categories; }
        public List<AdminProjectPerformanceDTO> getRows() { return rows; }
        public List<AdminProjectPerformanceDTO> getMatchingRows() { return matchingRows; }
        public int getTotalCount() { return totalCount; }
        public int getPage() { return page; }
        public int getPageCount() { return pageCount; }
    }
}
