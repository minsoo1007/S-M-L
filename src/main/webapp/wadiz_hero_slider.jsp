<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.List, wadiz.product.dto.HeroSlideDTO" %>
<%!
    private String heroEscape(String value) {
        if (value == null) return "";
        return value.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
                .replace("\"", "&quot;").replace("'", "&#39;");
    }
%>
<%
    List<HeroSlideDTO> slides = (List<HeroSlideDTO>) request.getAttribute("heroSlides");
    if (slides == null || slides.isEmpty()) {
        slides = List.of(new HeroSlideDTO("brand", "S-M-L", "새로운 아이디어를 세상에",
                "다양한 메이커의 도전을 만나보세요.", "", "", "#projectGrid", "프로젝트 둘러보기"));
    }
%>
<section class="hero-banner hero-slider-wrap hero-curation" id="heroSliderWrap" aria-label="추천 프로젝트 슬라이드">
    <% for (int i = 0; i < slides.size(); i++) {
        HeroSlideDTO slide = slides.get(i);
    %>
        <article class="hero-slide-item hero-curation-slide hero-curation--<%= heroEscape(slide.getTheme()) %><%= i == 0 ? " active" : "" %>"
                 aria-hidden="<%= i != 0 %>" data-index="<%= i %>">
            <% if (slide.getImageUrl() != null && !slide.getImageUrl().isEmpty()) { %>
                <img class="hero-curation-image" src="<%= heroEscape(slide.getImageUrl()) %>" alt=""
                     decoding="async" onerror="this.hidden=true">
            <% } %>
            <div class="hero-curation-overlay"></div>
            <div class="hero-banner-content hero-curation-content">
                <span class="hero-curation-tag"><%= heroEscape(slide.getLabel()) %></span>
                <h2><%= heroEscape(slide.getTitle()) %></h2>
                <% if (slide.getMetric() != null && !slide.getMetric().isEmpty()) { %>
                    <div class="hero-curation-metric"><%= heroEscape(slide.getMetric()) %></div>
                <% } %>
                <% if (slide.getDescription() != null && !slide.getDescription().isBlank()) { %>
                    <p><%= heroEscape(slide.getDescription()) %></p>
                <% } %>
                <a class="hero-curation-cta" href="<%= heroEscape(slide.getLinkUrl()) %>" <%= i == 0 ? "" : "tabindex=\"-1\"" %>>
                    <%= heroEscape(slide.getButtonLabel()) %> <i class="fa-solid fa-arrow-right" aria-hidden="true"></i>
                </a>
            </div>
        </article>
    <% } %>
    <% if (slides.size() > 1) { %>
        <div class="hero-curation-navigation">
            <div class="hero-curation-tabs" role="group" aria-label="슬라이드 선택">
                <% for (int i = 0; i < slides.size(); i++) { %>
                    <button type="button" class="hero-curation-tab<%= i == 0 ? " active" : "" %>"
                            aria-pressed="<%= i == 0 %>" onclick="currentHeroSlide(<%= i %>)">
                        <span><%= heroEscape(slides.get(i).getLabel()) %></span>
                    </button>
                <% } %>
            </div>
            <div class="hero-curation-controls">
                <button type="button" onclick="moveHeroSlide(-1)" aria-label="이전 슬라이드"><i class="fa-solid fa-chevron-left" aria-hidden="true"></i></button>
                <span id="heroSlideCounter" aria-hidden="true">1 / <%= slides.size() %></span>
                <button type="button" onclick="moveHeroSlide(1)" aria-label="다음 슬라이드"><i class="fa-solid fa-chevron-right" aria-hidden="true"></i></button>
                <button type="button" id="heroAutoplayToggle" aria-label="자동 재생 일시정지" aria-pressed="false"><i class="fa-solid fa-pause" aria-hidden="true"></i></button>
            </div>
        </div>
    <% } %>
</section>
