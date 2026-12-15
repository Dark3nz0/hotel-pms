package com.enzo.pms.adapter.testkit;

import static org.assertj.core.api.Assertions.assertThatThrownBy;

import org.junit.jupiter.api.Test;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.WebApplicationType;

class ProductionGuardTest {

    @Test
    void refusesToStartTogetherWithAProductionProfile() {
        var app = new SpringApplication(TestkitApp.class);
        app.setWebApplicationType(WebApplicationType.NONE);
        app.setAdditionalProfiles("testkit", "prod");
        assertThatThrownBy(() -> app.run("--server.port=0"))
            .hasStackTraceContaining("must never run together with a production profile");
    }
}
