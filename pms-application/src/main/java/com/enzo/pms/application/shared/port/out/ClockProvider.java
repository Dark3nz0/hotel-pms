package com.enzo.pms.application.shared.port.out;

import com.enzo.pms.domain.shared.PropertyId;
import java.time.Instant;
import java.time.ZoneId;

/**
 * The only source of time. Application code never calls {@code Instant.now()}, so night audit, business dates and
 * tests are deterministic. A hotel lives in its own time zone.
 */
public interface ClockProvider {
    Instant now();

    ZoneId zoneOf(PropertyId property);
}
