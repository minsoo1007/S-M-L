package wadiz.admin.action;

import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.TimeUnit;
import javax.servlet.ServletContextEvent;
import javax.servlet.ServletContextListener;
import javax.servlet.annotation.WebListener;
import wadiz.admin.dao.AdminAutoPilotDAO;

@WebListener
public class AutoPilotScheduler implements ServletContextListener {

    private ScheduledExecutorService scheduler;

    @Override
    public void contextInitialized(ServletContextEvent sce) {
        scheduler = Executors.newSingleThreadScheduledExecutor();
        // 서버 시작 5분 후 첫 실행, 이후 1시간(60분)마다 무인 자동 운영 실행
        scheduler.scheduleAtFixedRate(() -> {
            try {
                AdminAutoPilotDAO autoDao = new AdminAutoPilotDAO();
                String result = autoDao.runFullAutoPilot("AUTO_SCHEDULER");
                autoDao.checkAndNotifyBossExceptions(); // 예외 건 발생 시 이메일 알림 발송
                System.out.println("[S-M-L 무인 스케줄러 실행 완료] " + result);
            } catch (Exception e) {
                System.err.println("[S-M-L 무인 스케줄러 오류] " + e.getMessage());
            }
        }, 5, 60, TimeUnit.MINUTES);
        System.out.println("✅ S-M-L 백그라운드 AI 무인 운영 스케줄러가 가동되었습니다. (주기: 1시간)");
    }

    @Override
    public void contextDestroyed(ServletContextEvent sce) {
        if (scheduler != null && !scheduler.isShutdown()) {
            scheduler.shutdownNow();
            System.out.println("⏹ S-M-L 백그라운드 AI 스케줄러가 정상 종료되었습니다.");
        }
    }
}