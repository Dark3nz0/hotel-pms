package com.enzo.pms.adapter.testkit;

import com.enzo.pms.application.shared.port.out.ClockProvider;
import com.enzo.pms.domain.shared.PropertyId;
import java.time.Instant;
import java.time.ZoneId;
import java.util.concurrent.atomic.AtomicReference;

/** A clock the conformance suite can freeze at an instant and release again. Real time when not frozen. */
public final class TestClockProvider implements ClockProvider {

    private final AtomicReference<Instant> frozenAt = new AtomicReference<>();
    private final ZoneId defaultZone;

    public TestClockProvider(ZoneId defaultZone) {
        this.defaultZone = defaultZone;
    }

    @Override
    public Instant now() {
        Instant frozen = frozenAt.get();
        return frozen != null ? frozen : Instant.now();
    }

    @Override
    public ZoneId zoneOf(PropertyId property) {
        return defaultZone;
    }

    public void freeze(Instant instant) {
        frozenAt.set(instant);
    }

    public void release() {
        frozenAt.set(null);
    }

    public boolean isFrozen() {
        return frozenAt.get() != null;
    }
}
