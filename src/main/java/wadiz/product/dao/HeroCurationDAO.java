package wadiz.product.dao;

import java.sql.*;
import java.time.LocalDate;
import java.time.ZoneId;
import java.text.NumberFormat;
import java.util.*;
import java.util.function.Predicate;
import java.util.logging.Logger;
import java.net.URI;
import wadiz.common.DBManager;
import wadiz.product.dto.HeroSlideDTO;
import wadiz.product.dto.ProductDTO;

/** 메인 상단의 성장 지원 큐레이션. 하단 검색·정렬과 독립적으로 편성한다. */
public class HeroCurationDAO {
    private static final Logger LOG = Logger.getLogger(HeroCurationDAO.class.getName());
    private static final long THREE_DAYS = 72 * 60 * 60L;
    private static final String KOREA_NOW = "DATE_ADD(UTC_TIMESTAMP(), INTERVAL 9 HOUR)";
    private static final int ROTATION_POOL = 5;

    private static class Candidate {
        int id;
        String makerKey;
        long target;
        long amount;
        long secondsLeft;
        int supporters;
        int approvalAge = -1;
        long views;

        double rate() { return target > 0 ? amount * 100.0 / target : 0; }
    }

    public List<HeroSlideDTO> getSlides(Set<Integer> featuredIds) {
        List<HeroSlideDTO> slides = new ArrayList<>();
        try (Connection conn = DBManager.getConnection()) {
            List<Candidate> candidates = loadCandidates(conn);
            loadApprovalAges(conn, candidates);
            boolean viewsAvailable = loadViews(conn, candidates);
            Set<Integer> usedIds = new HashSet<>();
            Set<String> usedMakers = new HashSet<>();
            ProductDAO products = new ProductDAO();
            long day = LocalDate.now(ZoneId.of("Asia/Seoul")).toEpochDay();

            addProject(slides, candidates, c -> c.approvalAge >= 0 && c.approvalAge < 7,
                    Comparator.comparingInt(c -> c.approvalAge), "new", day, usedIds, usedMakers, featuredIds, products);
            addProject(slides, candidates, c -> c.target > 0 && c.rate() >= 80 && c.rate() < 100 && c.secondsLeft > THREE_DAYS,
                    Comparator.comparingDouble(Candidate::rate).reversed(), "goal", day, usedIds, usedMakers, featuredIds, products);
            addProject(slides, candidates, c -> c.secondsLeft <= THREE_DAYS,
                    Comparator.comparingLong(c -> c.secondsLeft), "closing", day, usedIds, usedMakers, featuredIds, products);
            if (viewsAvailable && !candidates.isEmpty()) {
                List<Long> viewCounts = new ArrayList<>();
                for (Candidate c : candidates) viewCounts.add(c.views);
                Collections.sort(viewCounts);
                long median = viewCounts.get((viewCounts.size() - 1) / 2);
                addProject(slides, candidates, c -> c.supporters > 0 && c.views <= median,
                        Comparator.comparingLong(c -> c.views), "discover", day, usedIds, usedMakers, featuredIds, products);
            }
            addAdminBanner(conn, slides);
        } catch (Exception e) {
            LOG.warning("Hero curation unavailable: " + e.getMessage());
        }

        if (slides.isEmpty()) {
            slides.add(new HeroSlideDTO("brand", "S-M-L", "새로운 아이디어를 세상에",
                    "메이커의 도전에 함께하고 새로운 프로젝트를 만나보세요.", "",
                    "", "#projectGrid", "프로젝트 둘러보기"));
        }
        return slides;
    }

    private List<Candidate> loadCandidates(Connection conn) throws SQLException {
        String sql = "SELECT p.id, p.maker, m.maker_id, p.total_amount, p.supporters, "
                + "m.target_amount, TIMESTAMPDIFF(SECOND, " + KOREA_NOW + ", p.funding_end_at) AS seconds_left "
                + "FROM wadiz_product p LEFT JOIN wadiz_project_meta m ON p.id = m.product_id "
                + "WHERE COALESCE(m.status, 'APPROVED') = 'APPROVED' AND p.funding_state = 'OPEN' "
                + "AND p.funding_end_at > " + KOREA_NOW;
        List<Candidate> candidates = new ArrayList<>();
        try (PreparedStatement stmt = conn.prepareStatement(sql); ResultSet rs = stmt.executeQuery()) {
            while (rs.next()) {
                Candidate c = new Candidate();
                c.id = rs.getInt("id");
                String makerId = rs.getString("maker_id");
                String makerName = rs.getString("maker");
                c.makerKey = makerId != null && !makerId.isBlank() && !"admin".equalsIgnoreCase(makerId)
                        ? "id:" + makerId : "name:" + (makerName == null || makerName.isBlank() ? c.id : makerName.trim());
                c.target = rs.getLong("target_amount");
                c.amount = rs.getLong("total_amount");
                c.supporters = rs.getInt("supporters");
                c.secondsLeft = rs.getLong("seconds_left");
                candidates.add(c);
            }
        }
        return candidates;
    }

    private void loadApprovalAges(Connection conn, List<Candidate> candidates) {
        String sql = "SELECT target_id, TIMESTAMPDIFF(DAY, MIN(created_at), NOW()) AS age "
                + "FROM wadiz_admin_audit_log WHERE target_type = 'PROJECT' AND action_type = 'PROJECT_APPROVED' "
                + "GROUP BY target_id HAVING MIN(created_at) BETWEEN DATE_SUB(NOW(), INTERVAL 7 DAY) AND NOW()";
        Map<String, Integer> ages = new HashMap<>();
        try (PreparedStatement stmt = conn.prepareStatement(sql); ResultSet rs = stmt.executeQuery()) {
            while (rs.next()) ages.put(rs.getString("target_id"), rs.getInt("age"));
            for (Candidate c : candidates) c.approvalAge = ages.getOrDefault(String.valueOf(c.id), -1);
        } catch (SQLException e) {
            LOG.warning("Hero new-project data unavailable: " + e.getMessage());
        }
    }

    private boolean loadViews(Connection conn, List<Candidate> candidates) {
        String sql = "SELECT product_id, COUNT(*) AS views FROM wadiz_view_log "
                + "WHERE viewed_at BETWEEN DATE_SUB(NOW(), INTERVAL 3 DAY) AND NOW() GROUP BY product_id";
        Map<Integer, Long> views = new HashMap<>();
        try (PreparedStatement stmt = conn.prepareStatement(sql); ResultSet rs = stmt.executeQuery()) {
            while (rs.next()) views.put(rs.getInt("product_id"), rs.getLong("views"));
            for (Candidate c : candidates) c.views = views.getOrDefault(c.id, 0L);
            return true;
        } catch (SQLException e) {
            LOG.warning("Hero discovery data unavailable: " + e.getMessage());
            return false;
        }
    }

    private void addProject(List<HeroSlideDTO> slides, List<Candidate> candidates, Predicate<Candidate> eligible,
                            Comparator<Candidate> order, String theme, long day, Set<Integer> usedIds,
                            Set<String> usedMakers, Set<Integer> featuredIds, ProductDAO products) {
        List<Candidate> pool = new ArrayList<>();
        for (Candidate c : candidates) if (eligible.test(c) && !usedIds.contains(c.id)) pool.add(c);
        // 다른 테마 및 하단 급상승 프로젝트와 겹치지 않는 후보를 먼저 선택한다.
        pool.sort(Comparator.<Candidate, Boolean>comparing(c -> usedMakers.contains(c.makerKey))
                .thenComparing(c -> featuredIds.contains(c.id)).thenComparing(order).thenComparingInt(c -> c.id));
        while (!pool.isEmpty()) {
            Candidate first = pool.get(0);
            int count = 0;
            while (count < Math.min(ROTATION_POOL, pool.size())
                    && usedMakers.contains(pool.get(count).makerKey) == usedMakers.contains(first.makerKey)
                    && featuredIds.contains(pool.get(count).id) == featuredIds.contains(first.id)) count++;
            Candidate chosen = pool.remove(Math.floorMod(day, count));
            ProductDTO p = products.getProductById(chosen.id);
            if (p == null || !p.isFundingOpen()) continue;
            slides.add(toSlide(theme, chosen, p));
            usedIds.add(chosen.id);
            usedMakers.add(chosen.makerKey);
            return;
        }
    }

    private HeroSlideDTO toSlide(String theme, Candidate c, ProductDTO p) {
        NumberFormat nf = NumberFormat.getIntegerInstance(Locale.KOREA);
        String label, metric, button;
        switch (theme) {
            case "new":
                label = "새로운 도전";
                metric = c.approvalAge == 0 ? "공개 첫날" : "공개 " + c.approvalAge + "일 경과";
                if (c.target > 0) metric += " · 목표 " + nf.format(c.target) + "원";
                button = "프로젝트 만나보기";
                break;
            case "goal":
                label = "목표까지 한 걸음";
                metric = (int) c.rate() + "% 달성 · 목표까지 " + nf.format(c.target - c.amount) + "원";
                button = "도전에 함께하기";
                break;
            case "closing":
                label = "마지막 기회";
                long hours = (c.secondsLeft + 3599) / 3600;
                metric = hours >= 24 ? "마감까지 " + (hours / 24) + "일 " + (hours % 24) + "시간"
                        : "마감까지 약 " + hours + "시간";
                button = "펀딩 참여하기";
                break;
            default:
                label = "숨은 발견";
                metric = "서포터 " + nf.format(c.supporters) + "명과 함께하는 도전";
                button = "프로젝트 발견하기";
        }
        String description = p.getCoreMessage();
        if (description == null || description.isBlank()) description = p.getMaker() + " · " + p.getCategory();
        return new HeroSlideDTO(theme, label, p.getTitle(), description, metric, safeUrl(p.getThumbnailUrl(), true),
                "Detail.wa?id=" + p.getId(), button);
    }

    private void addAdminBanner(Connection conn, List<HeroSlideDTO> slides) {
        String sql = "SELECT title, subtitle, image_url, link_url FROM wadiz_banner "
                + "WHERE is_active = 1 ORDER BY display_order ASC, banner_id DESC";
        try (PreparedStatement stmt = conn.prepareStatement(sql); ResultSet rs = stmt.executeQuery()) {
            while (rs.next()) {
                String title = rs.getString("title");
                String link = safeUrl(rs.getString("link_url"), false);
                if (title == null || title.isBlank() || link.isEmpty()) continue;
                slides.add(new HeroSlideDTO("brand", "S-M-L 기획전", title, rs.getString("subtitle"), "",
                        safeUrl(rs.getString("image_url"), true), link, "기획전 둘러보기"));
                break;
            }
        } catch (SQLException e) {
            LOG.warning("Hero admin banner unavailable: " + e.getMessage());
        }
    }

    private static String safeUrl(String value, boolean image) {
        if (value == null) return "";
        String url = value.trim();
        if (image && url.matches("(?s)^data:image/(png|jpeg|jpg|gif|webp);base64,[A-Za-z0-9+/=]+$")) return url;
        if (url.isEmpty() || url.startsWith("//") || url.contains("\\") || url.chars().anyMatch(Character::isISOControl)) return "";
        try {
            URI uri = URI.create(url.replace(" ", "%20"));
            String scheme = uri.getScheme();
            if (scheme == null || ("https".equalsIgnoreCase(scheme) || "http".equalsIgnoreCase(scheme)) && uri.getHost() != null)
                return url;
        } catch (IllegalArgumentException ignored) {}
        return "";
    }
}
