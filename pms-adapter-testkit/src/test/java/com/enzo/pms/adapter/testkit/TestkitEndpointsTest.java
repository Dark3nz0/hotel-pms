package com.enzo.pms.adapter.testkit;

import static org.assertj.core.api.Assertions.assertThat;

import com.enzo.pms.application.shared.port.out.ClockProvider;
import java.util.Map;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.client.TestRestTemplate;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.test.context.ActiveProfiles;

@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@ActiveProfiles("testkit")
class TestkitEndpointsTest {

    @Autowired TestRestTemplate http;
    @Autowired ClockProvider clock;

    @SuppressWarnings("unchecked")
    private Map<String, Object> post(String path, Object body) {
        var response = http.postForEntity(path, body, Map.class);
        assertThat(response.getStatusCode().is2xxSuccessful()).as(path + " -> " + response.getBody()).isTrue();
        return response.getBody();
    }

    @SuppressWarnings("unchecked")
    private ResponseEntityHolder whoami(String token) {
        var headers = new HttpHeaders();
        if (token != null) headers.setBearerAuth(token);
        var response = http.exchange("/test/whoami", HttpMethod.GET, new HttpEntity<>(headers), Map.class);
        return new ResponseEntityHolder(response.getStatusCode(), response.getBody());
    }

    record ResponseEntityHolder(org.springframework.http.HttpStatusCode status, Map<String, Object> body) {}

    @Test
    void tokensResolveToTheirOwnTenantAndRole() {
        var a = post("/test/tenants", Map.of("name", "a"));
        var b = post("/test/tenants", Map.of("name", "b"));
        var userA = post("/test/tenants/" + a.get("id") + "/users", Map.of("email", "a@example.test", "role", "front_desk"));
        var userB = post("/test/tenants/" + b.get("id") + "/users", Map.of("email", "b@example.test"));

        var meA = whoami((String) userA.get("token"));
        assertThat(meA.status()).isEqualTo(HttpStatus.OK);
        assertThat(meA.body()).containsEntry("tenantId", a.get("id")).containsEntry("role", "front_desk");

        var meB = whoami((String) userB.get("token"));
        assertThat(meB.body()).containsEntry("tenantId", b.get("id")).containsEntry("role", "owner");
        assertThat(userA.get("token")).isNotEqualTo(userB.get("token"));
    }

    @Test
    void unknownOrMissingTokenIsUnauthorized() {
        assertThat(whoami("tk_nope").status()).isEqualTo(HttpStatus.UNAUTHORIZED);
        assertThat(whoami(null).status()).isEqualTo(HttpStatus.UNAUTHORIZED);
    }

    @Test
    void invalidRoleOrTenantIsRejected() {
        var a = post("/test/tenants", Map.of("name", "c"));
        var badRole = http.postForEntity("/test/tenants/" + a.get("id") + "/users", Map.of("email", "x@example.test", "role", "god"), Map.class);
        assertThat(badRole.getStatusCode()).isEqualTo(HttpStatus.UNPROCESSABLE_ENTITY);
        var noTenant = http.postForEntity("/test/tenants/" + java.util.UUID.randomUUID() + "/users", Map.of("email", "x@example.test"), Map.class);
        assertThat(noTenant.getStatusCode()).isEqualTo(HttpStatus.NOT_FOUND);
    }

    @Test
    void clockFreezesAndReleases() {
        post("/test/clock", Map.of("now", "2100-01-01T12:00:00Z"));
        assertThat(clock.now()).hasToString("2100-01-01T12:00:00Z");
        http.delete("/test/clock");
        assertThat(clock.now().getEpochSecond()).isGreaterThan(java.time.Instant.parse("2026-01-01T00:00:00Z").getEpochSecond());
        var bad = http.postForEntity("/test/clock", Map.of("now", "yesterday"), Map.class);
        assertThat(bad.getStatusCode()).isEqualTo(HttpStatus.UNPROCESSABLE_ENTITY);
    }
}
