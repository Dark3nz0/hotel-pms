package com.enzo.pms.domain.shared;

import java.util.Objects;
import java.util.UUID;

/** Identifies a customer organisation. Every business row belongs to exactly one tenant. */
public record TenantId(UUID value) {
    public TenantId {
        Objects.requireNonNull(value, "tenant id");
    }
}
