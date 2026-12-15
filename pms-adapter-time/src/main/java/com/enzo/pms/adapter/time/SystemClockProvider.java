package com.enzo.pms.adapter.time;

import com.enzo.pms.application.shared.port.out.ClockProvider;
import com.enzo.pms.domain.shared.PropertyId;
import java.time.Instant;
import java.time.ZoneId;

/**
 * Real time. Until properties are stored, every property uses the default zone; later the zone comes from
 * {@code platform.property.time_zone}.
 */
public final class SystemClockProvider implements ClockProvider {

    private final ZoneId defaultZone;

    public SystemClockProvider(ZoneId defaultZone) {
        this.defaultZone = defaultZone;
    }

    @Override
    public Instant now() {
        return Instant.now();
    }

    @Override
    public ZoneId zoneOf(PropertyId property) {
        return defaultZone;
    }
}
