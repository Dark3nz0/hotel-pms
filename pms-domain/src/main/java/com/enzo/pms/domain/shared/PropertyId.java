package com.enzo.pms.domain.shared;

import java.util.Objects;
import java.util.UUID;

/** Identifies one hotel (property) inside a tenant. */
public record PropertyId(UUID value) {
    public PropertyId {
        Objects.requireNonNull(value, "property id");
    }
}
