package com.enzo.pms.adapter.testkit;

import com.enzo.pms.application.shared.port.out.ClockProvider;
import java.time.ZoneId;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.AutoConfiguration;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Import;
import org.springframework.context.annotation.Primary;
import org.springframework.context.annotation.Profile;
import org.springframework.core.env.Environment;

/**
 * Switched on only by the Spring profile {@code testkit}. It replaces the system clock and adds /test endpoints, so it must
 * never run in production: it refuses to start together with a production profile, and the module is only on the
 * classpath when the application is built with {@code -Ptestkit}.
 */
@AutoConfiguration
@Profile("testkit")
@Import(TestkitController.class)
public class TestkitAutoConfiguration {

    private static final Logger log = LoggerFactory.getLogger(TestkitAutoConfiguration.class);

    public TestkitAutoConfiguration(Environment environment) {
        if (environment.acceptsProfiles(org.springframework.core.env.Profiles.of("prod", "production"))) {
            throw new IllegalStateException("The testkit profile must never run together with a production profile.");
        }
        log.warn("TESTKIT ENABLED: /test endpoints, test clock and in-memory test tokens are active. Never use in production.");
    }

    @Bean
    @Primary
    TestClockProvider testClock(@Value("${pms.default-time-zone:America/Mexico_City}") String zone) {
        return new TestClockProvider(ZoneId.of(zone));
    }

    @Bean
    TestIdentityStore testIdentityStore() {
        return new TestIdentityStore();
    }
}
