package wadiz.order.payment;

import java.util.concurrent.*;
import javax.servlet.ServletContextEvent;
import javax.servlet.ServletContextListener;



public class FundingScheduler implements ServletContextListener {
    private ScheduledExecutorService executor;
    @Override public void contextInitialized(ServletContextEvent event) {
        executor=Executors.newSingleThreadScheduledExecutor(r -> {
            Thread t=new Thread(r,"sml-funding-test-worker");t.setDaemon(true);return t;
        });
        executor.scheduleWithFixedDelay(() -> {
            try {new FundingService().tick(new PortOne(event.getServletContext()));}
            catch(Exception e){event.getServletContext().log("펀딩 마감 처리 실패 (DB 적용/설정 확인)",e);}
        },10,60,TimeUnit.SECONDS);
    }
    @Override public void contextDestroyed(ServletContextEvent event) {
        if(executor!=null)executor.shutdownNow();
    }
}
