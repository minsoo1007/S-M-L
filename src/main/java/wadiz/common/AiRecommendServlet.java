package wadiz.common;

import java.io.*;
import java.net.HttpURLConnection;
import java.net.URL;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.*;
import javax.xml.parsers.DocumentBuilder;
import javax.xml.parsers.DocumentBuilderFactory;
import org.w3c.dom.Document;
import org.w3c.dom.NodeList;
import wadiz.product.dao.ProductDAO;

@WebServlet("/aiRecommend")
public class AiRecommendServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");
        String userQuery = request.getParameter("query");
        if (userQuery == null) userQuery = "";

        // 1. MySQL에서 실제 승인된 상품 목록 가져오기
        ProductDAO dao = new ProductDAO();
        String productList = dao.getProductListForAI();
        if (productList.isEmpty()) {
            productList = "현재 등록된 상품이 없습니다.";
        }

        // 2. 질문 키워드 감지 → 실시간 날씨 / 뉴스 정보 수집 (실시간 RAG)
        StringBuilder liveContext = new StringBuilder();
        if (userQuery.matches(".*(날씨|기온|온도|추워|더워|비|눈|우산|습도).*")) {
            String weatherInfo = fetchSeoulWeather();
            if (!weatherInfo.isEmpty()) {
                liveContext.append("- 현재 날씨: ").append(weatherInfo).append("\n");
            }
        }
        if (userQuery.matches(".*(뉴스|소식|이슈|트렌드|요즘|최신).*")) {
            String newsInfo = fetchLatestNews();
            if (!newsInfo.isEmpty()) {
                liveContext.append("- 오늘의 주요 뉴스:\n").append(newsInfo).append("\n");
            }
        }

        // 3. 시스템 프롬프트 구성
        String systemPrompt = "너는 크라우드 펀딩 플랫폼 'S-M-L'의 친절한 AI 컨시어지 챗봇이야.\n"
                + "[S-M-L 사이트 안내 정책]\n"
                + "- 결제 취소/환불: 100% 안심 펀딩 보증제 운영. 프로젝트 마감 전까지 마이페이지(MyPage.wa)에서 즉시 전액 취소 가능.\n"
                + "- 주문/배송 조회: 마이페이지 주문 상세에서 실시간 배송 위치와 전자 영수증 확인 가능.\n"
                + "- 프로젝트 오픈(메이커): 상단 '프로젝트 만들기(Maker.wa)' 메뉴에서 신청 가능.\n"
                + "- 고객센터 운영: 평일 09:00~18:00 (점심 12:00~13:00), 대표번호 1661-9056.\n\n"
                + (liveContext.length() > 0 ? "[실시간 외부 정보]\n" + liveContext.toString() + "\n" : "")
                + "[현재 진행 중인 펀딩 상품 목록]\n" + productList + "\n"
                + "[답변 규칙]\n"
                + "1. 상품 추천 질문에는 반드시 위 [펀딩 상품 목록]에 있는 상품만 1~2개 추천하고, 없는 상품은 절대 지어내지 마.\n"
                + "2. 환불·배송·메이커 질문에는 위 [사이트 안내 정책]을 바탕으로 정확히 답해 줘.\n"
                + "3. 모든 답변은 3~4문장 이내로 친절하고 간결하게 한국어로 작성해.\n"
                + "4. 상품을 추천할 때는 반드시 위 목록에 적힌 [상품명](Detail.wa?id=숫자) 링크를 숫자 변경 없이 그대로 복사해서 출력해.\n"
                + "5. [실시간 외부 정보]가 제공된 경우, 해당 날씨나 최신 뉴스를 먼저 자연스럽게 알려주고 어울리는 펀딩 상품이 있다면 "
                + "1개 같이 추천해 줘.";
				
        // 4. Ollama 로컬 서버(exaone3.5:2.4b)로 요청 전송
        URL url = new URL("http://10.10.55.92:11434/api/chat");
        HttpURLConnection conn = (HttpURLConnection) url.openConnection();
        conn.setRequestMethod("POST");
        conn.setRequestProperty("Content-Type", "application/json; charset=UTF-8");
        conn.setDoOutput(true);

        String jsonInput = "{"
                + "\"model\": \"exaone3.5:2.4b\","
                + "\"stream\": true,"
                + "\"messages\": ["
                + "  {\"role\": \"system\", \"content\": \"" + escapeJson(systemPrompt) + "\"},"
                + "  {\"role\": \"user\", \"content\": \"" + escapeJson(userQuery) + "\"}"
                + "]"
                + "}";

        try (OutputStream os = conn.getOutputStream()) {
            os.write(jsonInput.getBytes("UTF-8"));
        }

        // 5. 응답을 한 줄 올 때마다 즉시 프론트엔드로 실시간 스트리밍 전송
        response.setContentType("application/x-ndjson; charset=UTF-8");
        response.setHeader("Cache-Control", "no-cache");
        PrintWriter out = response.getWriter();

        try (BufferedReader br = new BufferedReader(
                new InputStreamReader(conn.getInputStream(), "UTF-8"))) {
            String line;
            while ((line = br.readLine()) != null) {
                out.println(line);
                out.flush();
            }
        }
    }

    // [실시간 날씨] Open-Meteo API (서울 기준, API 키 불필요)
    private String fetchSeoulWeather() {
        try {
            URL url = new URL("https://api.open-meteo.com/v1/forecast?latitude=37.5665&longitude=126.9780&current=temperature_2m,relative_humidity_2m,weather_code&timezone=Asia%2FSeoul");
            HttpURLConnection conn = (HttpURLConnection) url.openConnection();
            conn.setRequestMethod("GET");
            conn.setConnectTimeout(3000);
            conn.setReadTimeout(3000);

            if (conn.getResponseCode() != 200) return "";

            StringBuilder sb = new StringBuilder();
            try (BufferedReader br = new BufferedReader(new InputStreamReader(conn.getInputStream(), "UTF-8"))) {
                String line;
                while ((line = br.readLine()) != null) sb.append(line);
            }

            String json = sb.toString();
            int currentIdx = json.indexOf("\"current\":");
            if (currentIdx == -1) return "";
            String currentBlock = json.substring(currentIdx);

            String temp = extractJsonValue(currentBlock, "temperature_2m");
            String humidity = extractJsonValue(currentBlock, "relative_humidity_2m");
            String codeStr = extractJsonValue(currentBlock, "weather_code");
            String condition = parseWeatherCode(codeStr);

            return "서울 기준 기온 " + temp + "°C, 습도 " + humidity + "%, 상태: " + condition;
        } catch (Exception e) {
            return "";
        }
    }

    // [실시간 뉴스] Google News 한국어 RSS (최신 헤드라인 5건, API 키 불필요)
    private String fetchLatestNews() {
        try {
            URL url = new URL("https://news.google.com/rss?hl=ko&gl=KR&ceid=KR:ko");
            HttpURLConnection conn = (HttpURLConnection) url.openConnection();
            conn.setRequestMethod("GET");
            conn.setRequestProperty("User-Agent", "Mozilla/5.0");
            conn.setConnectTimeout(3000);
            conn.setReadTimeout(3000);

            if (conn.getResponseCode() != 200) return "";

            DocumentBuilderFactory factory = DocumentBuilderFactory.newInstance();
            DocumentBuilder builder = factory.newDocumentBuilder();
            Document doc = builder.parse(conn.getInputStream());

            NodeList items = doc.getElementsByTagName("item");
            StringBuilder sb = new StringBuilder();
            int limit = Math.min(items.getLength(), 5);
            for (int i = 0; i < limit; i++) {
                NodeList children = items.item(i).getChildNodes();
                for (int j = 0; j < children.getLength(); j++) {
                    if ("title".equals(children.item(j).getNodeName())) {
                        sb.append("  ").append(i + 1).append(". ")
                          .append(children.item(j).getTextContent().trim()).append("\n");
                        break;
                    }
                }
            }
            return sb.toString();
        } catch (Exception e) {
            return "";
        }
    }

    private String extractJsonValue(String json, String key) {
        Matcher m = Pattern.compile("\"" + key + "\":([0-9.\\-]+)").matcher(json);
        return m.find() ? m.group(1) : "?";
    }

    private String parseWeatherCode(String codeStr) {
        try {
            int code = Integer.parseInt(codeStr);
            if (code == 0) return "맑음";
            if (code <= 3) return "구름 조금/흐림";
            if (code == 45 || code == 48) return "안개";
            if (code >= 51 && code <= 67) return "비/이슬비";
            if (code >= 71 && code <= 77) return "눈";
            if (code >= 80 && code <= 82) return "소나기";
            if (code >= 95) return "뇌우";
        } catch (Exception ignored) {}
        return "보통";
    }

    private String escapeJson(String text) {
        if (text == null) return "";
        return text.replace("\\", "\\\\")
                   .replace("\"", "\\\"")
                   .replace("\n", "\\n")
                   .replace("\r", "");
    }
}