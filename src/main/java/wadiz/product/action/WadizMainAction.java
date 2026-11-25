package wadiz.product.action;

import java.time.LocalTime;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;

import java.time.format.DateTimeFormatter;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.HashSet;
import java.util.HashMap;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.product.dao.ProductDAO;
import wadiz.product.dao.HeroCurationDAO;
import wadiz.product.dto.ProductDTO;
import wadiz.product.dto.ProjectRankingDTO;
import wadiz.cart.dao.WishDAO;
import wadiz.product.dao.SearchDAO;

public class WadizMainAction implements Action {
    private static final int RANKING_VIEW_WINDOW_MINUTES = 30;
    private static final int RANKING_REFRESH_SECONDS = 60;
    private static final int KEYWORD_REFRESH_SECONDS = 60;
    private static final long SEARCH_COOLDOWN_MS = 60_000L;
    private static final String SEARCH_HISTORY_KEY = "popularKeywordLastCounted";
    private static final DateTimeFormatter RANKING_TIME_FORMAT = DateTimeFormatter.ofPattern("HH:mm");
    // Action은 요청마다 생성되므로 집계 결과만 공유한다. 조회수/달성률/검색어는 독립 캐시다.
    private static final RankingCache<ProjectRankingDTO> VIEWS_CACHE = new RankingCache<>();
    private static final RankingCache<ProjectRankingDTO> RATE_CACHE = new RankingCache<>();
    private static final RankingCache<String> KEYWORD_CACHE = new RankingCache<>();

    @FunctionalInterface
    private interface RankingLoader<T> {
        List<T> load() throws Exception;
    }

    private static class RankingSnapshot<T> {
        final long bucket;
        final List<T> entries;
        final String time;

        RankingSnapshot(long bucket, List<T> entries) {
            this.bucket = bucket;
            this.entries = List.copyOf(entries);
            this.time = LocalTime.now().format(RANKING_TIME_FORMAT);
        }
    }

    private static class RankingCache<T> {
        private RankingSnapshot<T> snapshot;

        synchronized RankingSnapshot<T> get(int refreshSeconds, RankingLoader<T> loader) throws Exception {
            long bucket = System.currentTimeMillis() / (refreshSeconds * 1000L);
            if (snapshot == null || snapshot.bucket != bucket) {
                snapshot = new RankingSnapshot<>(bucket, loader.load());
            }
            return snapshot;
        }
    }

    @Override
    public ActionForward execute(HttpServletRequest request, HttpServletResponse response) throws Exception {
        request.setCharacterEncoding("UTF-8");
        String partial = request.getParameter("partial");
        ProductDAO productDao = new ProductDAO();
        
        if ("popularKeywords".equals(partial)) {
            SearchDAO dao = new SearchDAO();
            response.setHeader("Cache-Control", "no-store");
            if (!loadPopularKeywords(request, dao)) {
                response.sendError(HttpServletResponse.SC_SERVICE_UNAVAILABLE);
                return null;
            }

            ActionForward forward = new ActionForward();
            forward.setPath("/wadiz_popular_keywords.jsp");

            return forward;
        }
        
        if ("ranking".equals(partial)) {
            response.setHeader("Cache-Control", "no-store");
            if (!loadRanking(request, productDao, request.getParameter("metric"))) {
                response.sendError(HttpServletResponse.SC_SERVICE_UNAVAILABLE);
                return null;
            }
            ActionForward forward = new ActionForward();
            forward.setPath("/wadiz_ranking_list.jsp");
            return forward;
        }

        String category = request.getParameter("category") != null ? request.getParameter("category") : "ALL";
        String keyword = request.getParameter("keyword") != null ? request.getParameter("keyword") : "";
        
        SearchDAO searchDao = new SearchDAO();

        String sort = request.getParameter("sort") != null ? request.getParameter("sort") : "amount";
        if (!Set.of("amount", "rate", "closing", "supporters").contains(sort)) sort = "amount";

        // 검색 제출(POST)에서만 기록하고 검색 결과는 GET으로 이동한다.
        if (partial == null && "POST".equals(request.getMethod())
                && "true".equals(request.getParameter("search"))) {
            recordSearchKeyword(request, searchDao, keyword, category);
            ActionForward forward = new ActionForward();
            forward.setRedirect(true);
            forward.setPath("Main.wa?category=" + URLEncoder.encode(category, StandardCharsets.UTF_8)
                    + "&sort=" + URLEncoder.encode(sort, StandardCharsets.UTF_8)
                    + "&keyword=" + URLEncoder.encode(keyword, StandardCharsets.UTF_8));
            return forward;
        }
        
        WishDAO wishDao = new WishDAO();

        List<ProductDTO> productList = productDao.getMainProductList(category, keyword, sort);
        
        Map<String, String> loginUser = (Map<String, String>) request.getSession().getAttribute("loginUser");
        String userId = (String) request.getSession().getAttribute("user_id");
        if (userId == null && loginUser != null) userId = loginUser.get("userId");
        if (userId == null) userId = "user1";

        List<ProductDTO> myWishProducts = wishDao.getWishList(userId);
        Set<Integer> wishedIds = new HashSet<Integer>();
        for (ProductDTO wp : myWishProducts) {
            wishedIds.add(wp.getId());
        }

        request.setAttribute("productList", productList);
        request.setAttribute("wishedIds", wishedIds);
        request.setAttribute("sort", sort);

        ActionForward forward = new ActionForward();
        forward.setRedirect(false);
        if ("projects".equals(partial)) {
            response.setHeader("Cache-Control", "no-store");
            forward.setPath("/wadiz_project_grid.jsp");
            return forward;
        }

        request.setAttribute("category", category);
        request.setAttribute("keyword", keyword);
        request.setAttribute("categoryList", productDao.getCategories());
        
        loadRanking(request, productDao, "views");
        loadPopularKeywords(request, searchDao);

        Set<Integer> featuredIds = new HashSet<>();
        List<ProductDTO> globalTrending = "ALL".equals(category) && keyword.isBlank() && "amount".equals(sort)
                ? productList : productDao.getTrendingProjects("ALL", "");
        for (ProductDTO product : globalTrending) {
            if (product.getTrendingRank() > 0) featuredIds.add(product.getId());
        }
        request.setAttribute("heroSlides", new HeroCurationDAO().getSlides(featuredIds));

        forward.setPath("./wadiz_main.jsp");
        return forward;
    }

    @SuppressWarnings("unchecked")
    private void recordSearchKeyword(HttpServletRequest request, SearchDAO searchDao, String keyword, String category) {
        String normalized = SearchDAO.normalizeKeyword(keyword);
        if (normalized.isEmpty() || normalized.length() > 100) return;

        HttpSession session = request.getSession();
        synchronized (session) {
            long now = System.currentTimeMillis();
            Map<String, Long> recent = (Map<String, Long>) session.getAttribute(SEARCH_HISTORY_KEY);
            if (recent == null) recent = new HashMap<>();
            recent.entrySet().removeIf(entry -> now - entry.getValue() >= SEARCH_COOLDOWN_MS);

            if (!recent.containsKey(normalized) && searchDao.saveKeyword(normalized, category)) {
                recent.put(normalized, now);
            }
            session.setAttribute(SEARCH_HISTORY_KEY, recent);
        }
    }

    private boolean loadPopularKeywords(HttpServletRequest request, SearchDAO searchDao) {
        try {
            RankingSnapshot<String> snapshot = KEYWORD_CACHE.get(KEYWORD_REFRESH_SECONDS, searchDao::getPopularKeywords);
            request.setAttribute("popularKeywords", snapshot.entries);
            request.setAttribute("keywordRefreshSeconds", KEYWORD_REFRESH_SECONDS);
            return true;
        } catch (Exception e) {
            request.getServletContext().log("Failed to load popular keywords", e);
            request.setAttribute("popularKeywords", Collections.emptyList());
            request.setAttribute("keywordRefreshSeconds", KEYWORD_REFRESH_SECONDS);
            return false;
        }
    }

    private boolean loadRanking(HttpServletRequest request, ProductDAO productDao, String metric) {
        boolean byViews = !"rate".equals(metric);
        request.setAttribute("rankingMetric", byViews ? "views" : "rate");
        request.setAttribute("rankingRefreshSeconds", RANKING_REFRESH_SECONDS);
        try {
            RankingCache<ProjectRankingDTO> cache = byViews ? VIEWS_CACHE : RATE_CACHE;
            RankingSnapshot<ProjectRankingDTO> snapshot = cache.get(RANKING_REFRESH_SECONDS,
                    () -> productDao.getTopRankings(byViews, RANKING_VIEW_WINDOW_MINUTES));
            request.setAttribute("rankingEntries", snapshot.entries);
            request.setAttribute("rankingTime", snapshot.time);
            return true;
        } catch (Exception e) {
            request.getServletContext().log("Failed to load project ranking", e);
            request.setAttribute("rankingEntries", Collections.emptyList());
            request.setAttribute("rankingTime", "");
            return false;
        }
    }
}
