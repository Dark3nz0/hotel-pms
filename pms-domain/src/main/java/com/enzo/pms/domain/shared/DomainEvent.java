package com.enzo.pms.domain.shared;

import java.time.Instant;
import java.util.UUID;

/**
 * A business fact that already happened, named in the past tense ("reservation.created").
 * Published fields are never renamed or removed; add a new schema version instead (ADR 0002).
 */
public interface DomainEvent {
    UUID eventId();

    /** Stable event name, for example {@code reservation.created}. */
    String type();

    int schemaVersion();

    TenantId tenantId();

    Instant occurredAt();
}
