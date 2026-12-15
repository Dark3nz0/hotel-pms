package com.enzo.pms.adapter.testkit;

import java.security.SecureRandom;
import java.util.Base64;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;

/**
 * In-memory tenants, users and opaque bearer tokens. Lives and dies with the process; nothing is persisted.
 * Production authentication is an OAuth2 resource server added later (FND-8); this store is never part of it.
 */
public final class TestIdentityStore {

    public static final Set<String> ROLES =
        Set.of("owner", "manager", "front_desk", "housekeeping", "finance", "viewer");

    public record Tenant(UUID id, String name) {}

    public record Identity(UUID tenantId, UUID userId, String email, String role) {}

    private final Map<UUID, Tenant> tenants = new ConcurrentHashMap<>();
    private final Map<String, Identity> tokens = new ConcurrentHashMap<>();
    private final SecureRandom random = new SecureRandom();

    public Tenant createTenant(String name) {
        Tenant tenant = new Tenant(UUID.randomUUID(), name);
        tenants.put(tenant.id(), tenant);
        return tenant;
    }

    public Optional<Tenant> tenant(UUID id) {
        return Optional.ofNullable(tenants.get(id));
    }

    /** Creates a user of the tenant and returns the token that identifies it. */
    public String createUser(Tenant tenant, String email, String role) {
        byte[] bytes = new byte[24];
        random.nextBytes(bytes);
        String token = "tk_" + Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
        tokens.put(token, new Identity(tenant.id(), UUID.randomUUID(), email, role));
        return token;
    }

    public Optional<Identity> resolve(String token) {
        return Optional.ofNullable(tokens.get(token));
    }
}
