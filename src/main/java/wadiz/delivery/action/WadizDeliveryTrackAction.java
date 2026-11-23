package wadiz.delivery.action;

import wadiz.common.Action;
import wadiz.common.ActionForward;
import wadiz.delivery.dao.DeliveryDAO;

import java.io.*;
import java.net.URI;
import java.net.http.*;
import java.time.Duration;
import java.util.Properties;
import javax.servlet.ServletException;
import javax.servlet.http.*;
import wadiz.order.payment.FundingWeb;

public class WadizDeliveryTrackAction implements Action {
    private static final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
    private static final String QUERY = "{track(carrierId:$carrier,trackingNumber:$number){"
            + "lastEvent{status{name code}} events(last:20){edges{node{time status{name} description}}}}}";

    public ActionForward execute(HttpServletRequest req, HttpServletResponse res) throws Exception {
        res.setHeader("Cache-Control", "no-store");
        String user = FundingWeb.user(req.getSession(false));
        if (user == null) { res.sendError(401); return null; }
        int id;
        try { id = Integer.parseInt(req.getParameter("order_id")); }
        catch (NumberFormatException e) { res.sendError(400); return null; }

        String[] shipment;
        boolean adminView = "finance".equals(req.getParameter("view"));
        if (adminView && !"admin".equalsIgnoreCase(String.valueOf(req.getSession(false).getAttribute("role")))) {
            res.sendError(403);
            return null;
        }
        try { shipment = adminView ? new DeliveryDAO().findForAdmin(id) : new DeliveryDAO().find(id, user); }
        catch (Exception e) { throw new ServletException(e); }
        if (shipment == null) { res.sendError(404); return null; }
        String carrier = shipment[0], number = shipment[1];
        String message = "등록된 운송장이 없습니다.";
        if (carrier != null && !carrier.isBlank() && number != null && !number.isBlank()) {
            req.setAttribute("number", number);
            req.setAttribute("carrier", carrier);
            message = "배송 정보를 조회할 수 없습니다.";
            Properties config = new Properties();
            try (InputStream in = req.getServletContext().getResourceAsStream("/WEB-INF/delivery.properties")) {
                if (in != null) config.load(in);
            }
            String key = config.getProperty("clientId", "").trim();
            String secret = config.getProperty("clientSecret", "").trim();
            if (key.isEmpty() || secret.isEmpty()) {
                message = "배송 조회 API 인증 정보가 설정되지 않았습니다.";
            } else {
                String body = wadiz.order.payment.PortOne.json(java.util.Map.of(
                        "query", "query Track($carrier:ID!,$number:String!)" + QUERY,
                        "variables", java.util.Map.of("carrier", carrier.trim(), "number", number.trim())));
                HttpRequest call = HttpRequest.newBuilder(URI.create("https://apis.tracker.delivery/graphql"))
                        .timeout(Duration.ofSeconds(15)).header("Content-Type", "application/json")
                        .header("Authorization", "TRACKQL-API-KEY " + key + ":" + secret)
                        .POST(HttpRequest.BodyPublishers.ofString(body)).build();
                try {
                    HttpResponse<String> reply = client.send(call, HttpResponse.BodyHandlers.ofString());
                    if (reply.statusCode() == 200) req.setAttribute("tracking", reply.body());
                } catch (InterruptedException e) { Thread.currentThread().interrupt(); }
                  catch (IOException e) { req.getServletContext().log("Delivery lookup failed", e); }
            }
        }
        java.util.Map<String, Object> data = new java.util.LinkedHashMap<>();
        data.put("carrier", carrier);
        data.put("number", number);
        data.put("message", message);
        data.put("tracking", req.getAttribute("tracking"));
        res.setContentType("application/json; charset=UTF-8");
        res.getWriter().write(wadiz.order.payment.PortOne.json(data));
        return null;
    }
}

