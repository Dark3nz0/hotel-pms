package com.enzo.pms.bootstrap.api.config;

import com.enzo.pms.adapter.time.SystemClockProvider;
import com.enzo.pms.application.shared.port.out.ClockProvider;
import java.time.ZoneId;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnMissingBean;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration(proxyBeanMethods = false)
class ClockConfiguration {

    @Bean
    @ConditionalOnMissingBean(ClockProvider.class)
    ClockProvider systemClock(@Value("${pms.default-time-zone:America/Mexico_City}") String zone) {
        return new SystemClockProvider(ZoneId.of(zone));
    }
}
