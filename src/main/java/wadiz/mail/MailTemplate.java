package wadiz.mail;

import java.text.NumberFormat;
import java.util.Locale;

final class MailTemplate {
    private MailTemplate() {}
    static String money(long amount) { return NumberFormat.getIntegerInstance(Locale.KOREA).format(amount) + "원"; }
    static String escape(String s) {
        if (s == null) return "-";
        return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
                .replace("\"", "&quot;").replace("'", "&#39;");
    }
    static String row(String label, String value) {
        return "<tr><td style='padding:10px;color:#666;border-bottom:1px solid #eee'>" + escape(label)
            + "</td><td style='padding:10px;color:#222;border-bottom:1px solid #eee'>" + escape(value) + "</td></tr>";
    }
    static String render(MailType type, String description, String rows) {
        return "<!doctype html><html lang='ko'><head><meta charset='UTF-8'></head><body style='margin:0;background:#f4f6f7;font-family:Arial,sans-serif;color:#222'>"
            + "<table role='presentation' width='100%' cellspacing='0' cellpadding='0'><tr><td align='center' style='padding:24px'>"
            + "<table role='presentation' width='100%' style='max-width:600px;background:#fff;border:1px solid #eee' cellspacing='0' cellpadding='0'>"
            + "<tr><td style='padding:24px;color:#00a5a5;font-size:24px;font-weight:bold'>S-M-L</td></tr>"
            + "<tr><td style='padding:0 24px 24px'><h1 style='font-size:22px'>" + escape(type.title) + "</h1>"
            + "<p style='line-height:1.7'>" + escape(description) + "</p><table width='100%' cellspacing='0' cellpadding='0'>" + rows
            + "</table><p style='margin-top:28px;color:#777;font-size:13px'>서비스 이용에 따른 자동 발송 안내입니다.</p>"
            + "</td></tr></table></td></tr></table></body></html>";
    }
}
