package wadiz.mail;

import java.util.Properties;
import javax.mail.*;
import javax.mail.internet.*;

final class MailSender {
	private final String username;
	private final String password;
	private final Session session;

	MailSender(String username, String password) {
		this.username = username;
		this.password = password;
		Properties p = new Properties();
		p.setProperty("mail.smtp.host", "smtp.gmail.com");
		p.setProperty("mail.smtp.port", "587");
		p.setProperty("mail.smtp.auth", "true");
		p.setProperty("mail.smtp.starttls.enable", "true");
		p.setProperty("mail.smtp.starttls.required", "true");
		p.setProperty("mail.smtp.ssl.checkserveridentity", "true");
		p.setProperty("mail.smtp.connectiontimeout", "10000");
		p.setProperty("mail.smtp.timeout", "10000");
		p.setProperty("mail.smtp.writetimeout", "10000");
		p.setProperty("mail.debug", "true");
		session = Session.getInstance(p);
	}

	void send(String email, String subject, String html) throws Exception {
		if (email == null || email.isBlank() || "user@wadiz.kr".equalsIgnoreCase(email.trim()))
			return;
		InternetAddress[] addresses = InternetAddress.parse(email.trim(), true);
		if (addresses.length != 1 || addresses[0].isGroup() || !addresses[0].getAddress().contains("@"))
			throw new AddressException("Single mailbox required");
		addresses[0].validate();
		MimeMessage message = new MimeMessage(session);
		message.setFrom(new InternetAddress(username, "S-M-L", "UTF-8"));
		message.setRecipient(Message.RecipientType.TO, addresses[0]);
		message.setSubject("[S-M-L] " + subject, "UTF-8");
		message.setContent(html, "text/html; charset=UTF-8");
		message.setSentDate(new java.util.Date());
		try (Transport transport = session.getTransport("smtp")) {
			message.saveChanges();
			transport.connect("smtp.gmail.com", 587, username, password);
			transport.sendMessage(message, message.getAllRecipients());
		}
	}
}
