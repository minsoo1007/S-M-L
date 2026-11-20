package wadiz.order.payment;

import java.io.*;
import java.net.*;
import java.net.http.*;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.*;


import javax.servlet.ServletContext;

public final class PortOne {
    private final Properties config = new Properties();
    private final HttpClient http = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
    public PortOne(ServletContext context) throws IOException {
        try (InputStream in = context.getResourceAsStream("/WEB-INF/portone.properties")) {
            if (in == null) throw new IOException("결제 설정 파일이 없습니다.");
            config.load(in);
        }
    }
    public String value(String key) {
        String value = config.getProperty(key, "").trim();
        if (value.isEmpty()) throw new IllegalStateException("결제 설정을 확인하세요: " + key);
        return value;
    }
    public static String segment(String s) {
        return URLEncoder.encode(s, StandardCharsets.UTF_8).replace("+", "%20");
    }
    public static String json(Object data) {
        if (data instanceof String) return "\"" + Json.escape((String)data) + "\"";
        if (data instanceof Integer || data instanceof Long) return data.toString();
        if (data instanceof Map) {
            StringJoiner entries = new StringJoiner(",", "{", "}");
            for (Map.Entry<?,?> entry : ((Map<?,?>)data).entrySet()) {
                entries.add(json((String)entry.getKey()) + ":" + json(entry.getValue()));
            }
            return entries.toString();
        }
        throw new IllegalArgumentException("Unsupported payment request field");
    }
    public Map<?,?> call(String method, String path, Map<String,?> body) throws Exception {
        HttpRequest.Builder req = HttpRequest.newBuilder(URI.create("https://api.portone.io"+path))
            .timeout(Duration.ofSeconds(15)).header("Authorization","PortOne "+value("apiSecret"))
            .header("Content-Type","application/json");
        req.method(method, body == null ? HttpRequest.BodyPublishers.noBody() : HttpRequest.BodyPublishers.ofString(json(body)));
        HttpResponse<String> res = http.send(req.build(), HttpResponse.BodyHandlers.ofString());
        if (res.statusCode()==404 && method.equals("GET")) return Collections.emptyMap();
        if (res.statusCode()/100!=2) throw new IOException("PortOne HTTP "+res.statusCode());
        return Json.object(res.body());
    }
    public Map<?,?> payment(String id) throws Exception {
        return call("GET","/payments/"+segment(id)+"?storeId="+segment(value("storeId")),null);
    }
    public void verify(String key,String customer,String issue,String channel) throws Exception {
        Map<?,?> info = call("GET","/billing-keys/"+segment(key)+"?storeId="+segment(value("storeId")),null);
        if (!"ISSUED".equals(info.get("status")) || !customer.equals(((Map<?,?>)info.get("customer")).get("id"))
            || !issue.equals(info.get("issueId")) || !value("storeId").equals(info.get("storeId")))
            throw new IllegalArgumentException("발급된 결제수단이 이 주문과 일치하지 않습니다.");
        List<?> channels=(List<?>)info.get("channels");
        if (channels==null || channels.stream().noneMatch(c->channel.equals(((Map<?,?>)c).get("key"))))
            throw new IllegalArgumentException("결제 채널을 확인하세요.");
    }
    static final class Json {
        private final String input;
        private int pos;
        private static final String ESCAPES = "\"\\/bfnrt";
        private static final String DECODED = "\"\\/\b\f\n\r\t";

        private Json(String input) { this.input = input; }

        static String escape(String value) {
            StringBuilder out = new StringBuilder();
            for (char c : value.toCharArray()) {
                int i = DECODED.indexOf(c);
                if (i >= 0) out.append('\\').append(ESCAPES.charAt(i));
                else if (c < 32) out.append(String.format("\\u%04x", (int)c));
                else out.append(c);
            }
            return out.toString();
        }

        static Map<?,?> object(String raw) throws IOException {
            Json reader = new Json(raw);
            Object result = reader.value(0);
            reader.space();
            if (!(result instanceof Map) || reader.pos != raw.length()) throw reader.invalid();
            return (Map<?,?>) result;
        }

        private IOException invalid() { return new IOException("Invalid payment JSON at offset " + pos); }
        private void space() {
            while (pos < input.length() && " \t\n\r".indexOf(input.charAt(pos)) >= 0) pos++;
        }
        private boolean take(char c) {
            space();
            if (pos >= input.length() || input.charAt(pos) != c) return false;
            pos++;
            return true;
        }

        private Object value(int depth) throws IOException {
            space();
            if (depth > 128 || pos == input.length()) throw invalid();
            char c = input.charAt(pos);
            if (c == '{') {
                pos++;
                Map<String,Object> map = new LinkedHashMap<>();
                if (take('}')) return map;
                do {
                    String key = string();
                    if (!take(':') || map.containsKey(key)) throw invalid();
                    map.put(key, value(depth + 1));
                } while (take(','));
                if (!take('}')) throw invalid();
                return map;
            }
            if (c == '[') {
                pos++;
                List<Object> list = new ArrayList<>();
                if (take(']')) return list;
                do { list.add(value(depth + 1)); } while (take(','));
                if (!take(']')) throw invalid();
                return list;
            }
            if (c == '"') return string();
            if (input.startsWith("true",pos)) { pos += 4; return true; }
            if (input.startsWith("false",pos)) { pos += 5; return false; }
            if (input.startsWith("null",pos)) { pos += 4; return null; }
            java.util.regex.Matcher m = NUMBER.matcher(input).region(pos,input.length());
            if (!m.lookingAt()) throw invalid();
            pos = m.end();
            try { return new java.math.BigDecimal(m.group()); }
            catch (NumberFormatException e) { throw invalid(); }
        }
        private static final java.util.regex.Pattern NUMBER = java.util.regex.Pattern.compile(
                "-?(?:0|[1-9][0-9]*)(?:\\.[0-9]+)?(?:[eE][+-]?[0-9]+)?");

        private String string() throws IOException {
            if (!take('"')) throw invalid();
            StringBuilder s = new StringBuilder();
            while (pos < input.length()) {
                char c = input.charAt(pos++);
                if (c == '"') return s.toString();
                if (c < 32) throw invalid();
                if (c != '\\') { s.append(c); continue; }
                if (pos == input.length()) throw invalid();
                char escaped = input.charAt(pos++);
                if (escaped == 'u') {
                    int code = 0;
                    for (int i=0; i<4; i++) {
                        if (pos == input.length()) throw invalid();
                        int digit = Character.digit(input.charAt(pos++),16);
                        if (digit < 0) throw invalid();
                        code = code * 16 + digit;
                    }
                    s.append((char)code);
                } else {
                    int index = ESCAPES.indexOf(escaped);
                    if (index < 0) throw invalid();
                    s.append(DECODED.charAt(index));
                }
            }
            throw invalid();
        }
    }
}
