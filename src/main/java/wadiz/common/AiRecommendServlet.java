package wadiz.common;

import java.io.*;
import java.net.HttpURLConnection;
import java.net.URL;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.*;
import wadiz.product.dao.ProductDAO;

@WebServlet("/aiRecommend")
public class AiRecommendServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");
        String userQuery = request.getParameter("query");

        // 1. MySQL에서 실제 승인된 상품 목록 가져오기
        ProductDAO dao = new ProductDAO();
        String productList = dao.getProductListForAI();

        if (productList.isEmpty()) {
            productList = "현재 등록된 상품이 없습니다.";
        }

     // 2. 시스템 프롬프트 구성
        String systemPrompt = "너는 크라우드 펀딩 플랫폼 'S-M-L'의 친절한 AI 컨시어지 챗봇이야.\n"
                + "[S-M-L 사이트 안내 정책]\n"
                + "- 결제 취소/환불: 100% 안심 펀딩 보증제 운영. 프로젝트 마감 전까지 마이페이지(MyPage.wa)에서 즉시 전액 취소 가능.\n"
                + "- 주문/배송 조회: 마이페이지 주문 상세에서 실시간 배송 위치와 전자 영수증 확인 가능.\n"
                + "- 프로젝트 오픈(메이커): 상단 '프로젝트 만들기(Maker.wa)' 메뉴에서 신청 가능.\n"
                + "- 고객센터 운영: 평일 09:00~18:00 (점심 12:00~13:00), 대표번호 1661-9056.\n\n"
                + "[현재 진행 중인 펀딩 상품 목록]\n" + productList + "\n"
                + "[답변 규칙]\n"
                + "1. 상품 추천 질문에는 반드시 위 [펀딩 상품 목록]에 있는 상품만 1~2개 추천하고, 없는 상품은 절대 지어내지 마.\n"
                + "2. 환불·배송·메이커 질문에는 위 [사이트 안내 정책]을 바탕으로 정확히 답해 줘.\n"
                + "3. 모든 답변은 3~4문장 이내로 친절하고 간결하게 한국어로 작성해.\n"
                + "4. 상품을 추천할 때는 반드시 위 목록에 적힌 [상품명](Detail.wa?id=숫자) 링크를 숫자 변경 없이 그대로 복사해서 출력해.";

        // 3. Ollama 로컬 서버(exaone3.5:2.4b)로 요청 전송
        URL url = new URL("http://10.10.55.92:11434/api/chat");
        HttpURLConnection conn = (HttpURLConnection) url.openConnection();
        conn.setRequestMethod("POST");
        conn.setRequestProperty("Content-Type", "application/json; charset=UTF-8");
        conn.setDoOutput(true);

        String jsonInput = "{"
                + "\"model\": \"exaone3.5:2.4b\","
                + "\"stream\": true,"  //한 줄씩 띄우기
                + "\"messages\": ["
                + "  {\"role\": \"system\", \"content\": \"" + escapeJson(systemPrompt) + "\"},"
                + "  {\"role\": \"user\", \"content\": \"" + escapeJson(userQuery) + "\"}"
                + "]"
                + "}";

        try (OutputStream os = conn.getOutputStream()) {
            os.write(jsonInput.getBytes("UTF-8"));
        }

        // 4. 응답을 모으지 않고, 한 줄 올 때마다 즉시 프론트엔드(JSP)로 실시간 전송
        response.setContentType("application/x-ndjson; charset=UTF-8");
        response.setHeader("Cache-Control", "no-cache");
        PrintWriter out = response.getWriter();

        try (BufferedReader br = new BufferedReader(
                new InputStreamReader(conn.getInputStream(), "UTF-8"))) {
            String line;
            while ((line = br.readLine()) != null) {
                out.println(line);
                out.flush(); // 버퍼를 비워 브라우저로 즉시 전송
            }
        }
    }

    private String escapeJson(String text) {
        if (text == null) return "";
        return text.replace("\\", "\\\\")
                   .replace("\"", "\\\"")
                   .replace("\n", "\\n")
                   .replace("\r", "");
    }
}