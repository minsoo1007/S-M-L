package wadiz.common;

import java.io.*;
import java.net.HttpURLConnection;
import java.net.URL;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.*;

@WebServlet("/aiTts")
public class AiTtsServlet extends HttpServlet {

    private static final String FISH_API_KEY = "REMOVED";
    private static final String FISH_REFERENCE_ID = "dd32a7e0338141aa973ea46b0081c1ee";

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");
        String text = request.getParameter("text");
        if (text == null || text.trim().isEmpty()) {
            response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
            return;
        }

        URL url = new URL("https://api.fish.audio/v1/tts");
        HttpURLConnection conn = (HttpURLConnection) url.openConnection();
        conn.setRequestMethod("POST");
        conn.setRequestProperty("Authorization", "Bearer " + FISH_API_KEY);
        conn.setRequestProperty("Content-Type", "application/json; charset=UTF-8");
        conn.setRequestProperty("model", "s2.1-pro-free");
        conn.setDoOutput(true);

        String jsonInput = "{"
                + "\"text\": \"" + escapeJson(text) + "\","
                + "\"reference_id\": \"" + FISH_REFERENCE_ID + "\","
                + "\"format\": \"mp3\""
                + "}";

        try (OutputStream os = conn.getOutputStream()) {
            os.write(jsonInput.getBytes("UTF-8"));
        }

        int status = conn.getResponseCode();
        if (status != 200) {
            response.setStatus(status);
            return;
        }

        response.setContentType("audio/mpeg");
        try (InputStream is = conn.getInputStream();
             OutputStream out = response.getOutputStream()) {
            byte[] buffer = new byte[4096];
            int bytesRead;
            while ((bytesRead = is.read(buffer)) != -1) {
                out.write(buffer, 0, bytesRead);
            }
            out.flush();
        }
    }

    private String escapeJson(String text) {
        if (text == null) return "";
        return text.replace("\\", "\\\\")
                   .replace("\"", "\\\"")
                   .replace("\n", " ")
                   .replace("\r", "");
    }
}