package com.enzo.pms.adapter.time;

import static org.assertj.core.api.Assertions.assertThat;

import com.enzo.pms.domain.shared.PropertyId;
import java.time.Instant;
import java.time.ZoneId;
import java.util.UUID;
import org.junit.jupiter.api.Test;

class SystemClockProviderTest {

    @Test
    void returnsRealTimeAndTheDefaultZone() {
        var clock = new SystemClockProvider(ZoneId.of("America/Mexico_City"));
        Instant before = Instant.now();
        assertThat(clock.now()).isBetween(before, Instant.now().plusSeconds(1));
        assertThat(clock.zoneOf(new PropertyId(UUID.randomUUID()))).isEqualTo(ZoneId.of("America/Mexico_City"));
    }
}
