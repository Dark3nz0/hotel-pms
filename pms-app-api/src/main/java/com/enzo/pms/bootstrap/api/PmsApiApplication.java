package com.enzo.pms.bootstrap.api;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

/** Entry point of the API container. Wires the adapters the API needs (ADR 0007). */
@SpringBootApplication
public class PmsApiApplication {
    public static void main(String[] args) {
        SpringApplication.run(PmsApiApplication.class, args);
    }
}
