package wadiz.mail;

import javax.servlet.ServletContextEvent;
import javax.servlet.ServletContextListener;

/** Register in web.xml before FundingScheduler. */
public final class MailListener implements ServletContextListener {
    @Override public void contextInitialized(ServletContextEvent event){MailService.start();}
    @Override public void contextDestroyed(ServletContextEvent event){MailService.stop();}
}
