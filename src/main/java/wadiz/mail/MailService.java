package wadiz.mail;

import java.sql.Connection;
import java.util.*;
import java.util.concurrent.*;
import java.util.logging.Logger;
import java.util.function.Function;
import static wadiz.mail.MailTemplate.*;

/** Call only after the corresponding business transaction has committed. */
public final class MailService {
	private static final Logger LOG = Logger.getLogger(MailService.class.getName());

	// ★ 임시 메일 발송 중단 스위치 (true: 일시 중단 / false: 정상 발송)
	private static final boolean TEMP_MAIL_PAUSED = false;

	private static volatile ThreadPoolExecutor worker;
	private static volatile MailSender sender;

	private MailService() {
	}

	static synchronized void start() {
		if (TEMP_MAIL_PAUSED) {
			LOG.info("MailService is temporarily paused (TEMP_MAIL_PAUSED = true).");
			return;
		}
		if (worker != null || !"true".equalsIgnoreCase(System.getenv("WADIZ_MAIL_ENABLED")))
			return;
		String user = System.getenv("WADIZ_MAIL_USERNAME"), pass = System.getenv("WADIZ_MAIL_APP_PASSWORD");
		if (user == null || user.isBlank() || pass == null || pass.isBlank()) {
			LOG.warning("Mail credentials missing; disabled");
			return;
		}
		sender = new MailSender(user.trim(), pass.replace(" ", ""));
		worker = new ThreadPoolExecutor(1, 1, 0L, TimeUnit.MILLISECONDS, new ArrayBlockingQueue<>(512), r -> {
			Thread t = new Thread(r, "wadiz-mail-worker");
			t.setDaemon(true);
			return t;
		});
	}

	static synchronized void stop() {
		ThreadPoolExecutor w = worker;
		worker = null;
		if (w != null) {
			w.shutdownNow();
		}
		sender = null;
	}

	@FunctionalInterface
	private interface Task {
		void run(MailSender sender) throws Exception;
	}

	private static void submit(String event, int id, Task task) {
		if (TEMP_MAIL_PAUSED)
			return;
		ThreadPoolExecutor w = worker;
		MailSender s = sender;
		if (w == null || s == null)
			return;
		try {
			w.execute(() -> {
				try {
					task.run(s);
				} catch (Exception e) {
					LOG.warning(event + " id=" + id + " mail failed: " + e.getClass().getSimpleName());
				}
			});
		} catch (RuntimeException e) {
			LOG.warning(event + " id=" + id + " mail queue unavailable");
		}
	}

	public static boolean goalReached(Connection c, int id) {
		if (worker == null)
			return false;
		try {
			return MailDAO.goalReached(c, id);
		} catch (Exception e) {
			LOG.warning("Goal lookup failed id=" + id);
			return false;
		}
	}

	public static List<String> fundingRecipients(Connection c, int id) {
		if (worker == null)
			return Collections.emptyList();
		try {
			return MailDAO.fundingRecipients(c, id);
		} catch (Exception e) {
			LOG.warning("Funding recipient lookup failed id=" + id);
			return Collections.emptyList();
		}
	}

	public static boolean settlementPending(Connection c, int id) {
		if (worker == null)
			return false;
		try {
			return MailDAO.settlementPending(c, id);
		} catch (Exception e) {
			LOG.warning("Settlement lookup failed id=" + id);
			return false;
		}
	}

	private static String orderRows(MailDAO.Order o) {
		return row("프로젝트", o.title) + row("주문번호", String.valueOf(o.id)) + row("리워드", o.reward);
	}

	private static void send(MailSender s, String email, MailType type, String desc, String rows) throws Exception {
		s.send(email, type.title, render(type, desc, rows));
	}

	private static void orderMail(int id, MailType type, String desc, Function<MailDAO.Order, String> extra) {
		submit(type.name(), id, s -> {
			MailDAO.Order o = MailDAO.order(id);
			if (o != null)
				send(s, o.email, type, desc, orderRows(o) + extra.apply(o));
		});
	}
	
	public static void sendPasswordReset(String email, String resetUrl) {
	    String safeUrl = resetUrl.replace("&", "&amp;")
	            .replace("\"", "&quot;")
	            .replace("<", "&lt;")
	            .replace(">", "&gt;");

	    String body = "<p>아래 링크에서 새 비밀번호를 설정해 주세요.</p>"
	            + "<p><a href=\"" + safeUrl + "\">비밀번호 재설정</a></p>"
	            + "<p>링크는 발급 후 15분 동안 한 번만 사용할 수 있습니다.</p>"
	            + "<p>직접 요청하지 않았다면 이 메일을 무시해 주세요.</p>";

	    submit("PASSWORD_RESET", 0,
	            mailSender -> mailSender.send(email, "[S-M-L] 비밀번호 재설정", body));
	}

	public static void reservationComplete(int id) {
		orderMail(id, MailType.RESERVATION, "결제 예약이 등록되었습니다. 펀딩 성공 후 등록한 결제수단으로 결제를 시도합니다.",
				o -> row("결제 예정 금액", money(o.amount)));
	}

	public static void projectGoalReached(int id) {
		submit("GOAL_REACHED", id, s -> {
			MailDAO.Project p = MailDAO.project(id, false);
			if (p != null)
				send(s, p.email, MailType.GOAL_REACHED, "프로젝트가 목표 금액에 도달했습니다. 최종 성공 여부는 모집 종료 시 확정됩니다.",
						row("프로젝트", p.title) + row("목표 금액", money(p.goal)));
		});
	}

	public static void fundingClosed(int id, boolean success, String title, List<String> recipients) {
		MailType type = success ? MailType.FUNDING_SUCCESS : MailType.FUNDING_FAILED;
		List<String> emails = new ArrayList<>(recipients);
		submit(type.name(), id, s -> {
			String rows = row("프로젝트", title);
			String buyerMessage = success ? "참여한 펀딩이 성공했습니다. 예약 결제 결과는 별도로 안내합니다."
					: "참여한 펀딩이 실패했습니다. 미결제 예약은 취소되며 이미 결제된 건은 별도 환불 안내를 확인해 주세요.";
			try {
				MailDAO.Project p = MailDAO.project(id, false);
				if (p != null)
					send(s, p.email, type,
							success ? "프로젝트가 성공적으로 종료되었습니다. 예약 결제 처리가 진행됩니다." : "프로젝트가 목표 금액 미달로 종료되었습니다.", rows);
			} catch (Exception e) {
				LOG.warning(type.name() + " maker mail failed project=" + id + " " + e.getClass().getSimpleName());
			}
			for (String email : emails) {
				try {
					send(s, email, type, buyerMessage, rows);
				} catch (Exception e) {
					LOG.warning(type.name() + " buyer mail failed project=" + id + " " + e.getClass().getSimpleName());
				}
			}
		});
	}

	public static void paymentComplete(int id) {
		orderMail(id, MailType.PAYMENT_SUCCESS, "실제 결제가 정상 완료되었습니다.", o -> row("결제 금액", money(o.amount)));
	}

	public static void paymentFailed(int id) {
		orderMail(id, MailType.PAYMENT_FAILED, "결제가 승인되지 않았습니다. 결제수단 및 주문 내역을 확인해 주세요.",
				o -> row("실패 사유", "결제사에서 실패 상태를 반환했습니다."));
	}

	public static void shippingChanged(int id, int projectId, String status) {
		if (!"SHIPPING".equals(status) && !"DELIVERED".equals(status))
			return;
		MailType type = "SHIPPING".equals(status) ? MailType.SHIPPING_STARTED : MailType.SHIPPING_COMPLETED;
		submit(type.name(), id, s -> {
			MailDAO.Order o = MailDAO.order(id);
			if (o == null || o.productId != projectId)
				return;
			String rows = orderRows(o);
			if (type == MailType.SHIPPING_STARTED) {
				try {
					String[] d = MailDAO.shipment(id);
					if ("dev.track.dummy".equals(d[0]))
						rows += row("배송 정보", "테스트 배송 데이터 (실제 운송장 아님)");
					else
						rows += row("택배사 코드", d[0]) + row("운송장 번호", d[1]);
				} catch (Exception e) {
					LOG.warning("Shipment info unavailable order=" + id);
				}
			}
			send(s, o.email, type, type == MailType.SHIPPING_STARTED ? "주문 배송이 시작되었습니다." : "주문 배송이 완료 상태로 변경되었습니다.",
					rows);
		});
	}

	public static void refundRequested(int orderId, long amount) {
		orderMail(orderId, MailType.REFUND_REQUESTED, "환불 신청이 접수되었습니다. 승인 및 실제 환불 완료는 별도로 안내됩니다.",
				o -> row("신청 환불 금액", money(amount)));
	}

	public static void refundApproved(int refundId) {
		refundMail(refundId, MailType.REFUND_APPROVED, "환불 신청이 승인되었습니다. 실제 환불 완료를 의미하지 않습니다.", null);
	}

	/** Connect only to a verified successful PG refund and committed DB state. */
	public static void refundCompleted(int refundId) {
		refundMail(refundId, MailType.REFUND_COMPLETED, "환불 처리가 완료되었습니다.", null);
	}

	/** Connect only after the rejection has been persisted. */
	public static void refundRejected(int refundId, String reason) {
		refundMail(refundId, MailType.REFUND_REJECTED, "환불 신청이 반려되었습니다.", reason);
	}

	private static void refundMail(int id, MailType type, String desc, String reason) {
		submit(type.name(), id, s -> {
			MailDAO.Refund r = MailDAO.refund(id);
			if (r == null)
				return;
			if (type == MailType.REFUND_COMPLETED && r.refundedAt == null)
				return;
			String rows = orderRows(r.order) + row("환불 번호", String.valueOf(id));
			if (type == MailType.REFUND_REJECTED)
				rows += row("반려 사유", reason);
			else
				rows += row("환불 금액", money(r.amount));
			send(s, r.order.email, type, desc, rows);
		});
	}

	public static void settlementComplete(int id) {
		submit("SETTLEMENT", id, s -> {
			MailDAO.Project p = MailDAO.project(id, true);
			if (p != null)
				send(s, p.email, MailType.SETTLEMENT, "프로젝트 정산이 승인되었습니다. 실제 계좌 입금 여부는 별도로 확인해 주세요.",
						row("프로젝트", p.title) + row("정산 예정 금액", money(p.paid - Math.round(p.paid * 0.20)))
								+ row("정산 승인 일시", p.settledAt));
		});
	}
}