package com.enzo.pms.adapter.testkit;

import java.time.Instant;
import java.time.format.DateTimeParseException;
import java.util.Map;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** Endpoints the conformance suite uses to set a scenario up. Exists only with the testkit profile. */
@RestController
@RequestMapping("/test")
class TestkitController {

    record CreateTenant(String name) {}

    record CreateUser(String email, String role) {}

    record SetClock(String now) {}

    private final TestIdentityStore identities;
    private final TestClockProvider clock;

    TestkitController(TestIdentityStore identities, TestClockProvider clock) {
        this.identities = identities;
        this.clock = clock;
    }

    @PostMapping("/tenants")
    ResponseEntity<?> createTenant(@RequestBody CreateTenant request) {
        if (request.name() == null || request.name().isBlank()) {
            return problem(HttpStatus.UNPROCESSABLE_ENTITY, "name is required");
        }
        var tenant = identities.createTenant(request.name());
        return ResponseEntity.status(HttpStatus.CREATED).body(Map.of("id", tenant.id(), "name", tenant.name()));
    }

    @PostMapping("/tenants/{tenantId}/users")
    ResponseEntity<?> createUser(@PathVariable UUID tenantId, @RequestBody CreateUser request) {
        var tenant = identities.tenant(tenantId);
        if (tenant.isEmpty()) {
            return problem(HttpStatus.NOT_FOUND, "tenant not found");
        }
        if (request.email() == null || request.email().isBlank()) {
            return problem(HttpStatus.UNPROCESSABLE_ENTITY, "email is required");
        }
        String role = request.role() == null ? "owner" : request.role();
        if (!TestIdentityStore.ROLES.contains(role)) {
            return problem(HttpStatus.UNPROCESSABLE_ENTITY, "unknown role " + role);
        }
        String token = identities.createUser(tenant.get(), request.email(), role);
        var identity = identities.resolve(token).orElseThrow();
        return ResponseEntity.status(HttpStatus.CREATED)
            .body(Map.of("userId", identity.userId(), "tenantId", tenantId, "role", role, "token", token));
    }

    /** Resolves a bearer token. Lets the suite prove that tokens map to the right tenant and role. */
    @GetMapping("/whoami")
    ResponseEntity<?> whoami(@RequestHeader(value = "Authorization", required = false) String authorization) {
        if (authorization == null || !authorization.startsWith("Bearer ")) {
            return problem(HttpStatus.UNAUTHORIZED, "bearer token required");
        }
        return identities.resolve(authorization.substring("Bearer ".length()).trim())
            .<ResponseEntity<?>>map(identity -> ResponseEntity.ok(Map.of(
                "tenantId", identity.tenantId(), "userId", identity.userId(),
                "email", identity.email(), "role", identity.role())))
            .orElseGet(() -> problem(HttpStatus.UNAUTHORIZED, "unknown token"));
    }

    @GetMapping("/clock")
    Map<String, Object> clockState() {
        return state();
    }

    @PostMapping("/clock")
    ResponseEntity<?> freezeClock(@RequestBody SetClock request) {
        try {
            clock.freeze(Instant.parse(request.now()));
        } catch (DateTimeParseException | NullPointerException e) {
            return problem(HttpStatus.UNPROCESSABLE_ENTITY, "now must be an ISO-8601 instant, for example 2100-01-01T12:00:00Z");
        }
        return ResponseEntity.ok(state());
    }

    @DeleteMapping("/clock")
    Map<String, Object> releaseClock() {
        clock.release();
        return state();
    }

    private Map<String, Object> state() {
        return Map.of("now", clock.now().toString(), "frozen", clock.isFrozen());
    }

    private static ResponseEntity<Map<String, Object>> problem(HttpStatus status, String detail) {
        return ResponseEntity.status(status).body(Map.of("status", status.value(), "title", status.getReasonPhrase(), "detail", detail));
    }
}
