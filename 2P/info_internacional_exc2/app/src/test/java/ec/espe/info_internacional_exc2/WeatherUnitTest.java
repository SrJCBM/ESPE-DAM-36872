package ec.espe.info_internacional_exc2;

import org.junit.Test;
import java.util.*;
import static org.junit.Assert.*;

public class WeatherUnitTest {
    @Test public void oldAndPartialMetricsNeedUpgrade() {
        assertFalse(new WeatherData(12, 0, "UTC", 0).hasCompleteMetrics());
        assertFalse(new WeatherData(12, 11, -1, 4, 0, "UTC", 0, true).hasCompleteMetrics());
        assertFalse(new WeatherData(12, 11, 101, 4, 0, "UTC", 0, true).hasCompleteMetrics());
        assertTrue(new WeatherData(12, 11, 64, 4, 0, "UTC", 0, true).hasCompleteMetrics());
    }
    @Test public void widgetTimestampUsesLocationZoneAndStaysShort() {
        assertEquals("09:00", new WeatherData(12, 0, "Asia/Tokyo", 0).updatedTimeText());
        assertEquals("19:00", new WeatherData(12, 0, "America/Guayaquil", 0).updatedTimeText());
    }

    @Test public void iconsDistinguishMissingDataDayNightAndRain() {
        assertEquals(R.drawable.weather_unknown, WeatherIcons.forWeather(null));
        assertEquals(R.drawable.weather_sun, WeatherIcons.forWeather(new WeatherData(18, 0, "UTC", 0, true)));
        assertEquals(R.drawable.weather_moon, WeatherIcons.forWeather(new WeatherData(18, 0, "UTC", 0, false)));
        assertEquals(R.drawable.weather_rain, WeatherIcons.forWeather(new WeatherData(18, 63, "UTC", 0, true)));
        assertEquals(R.drawable.weather_snow, WeatherIcons.forWeather(new WeatherData(-1, 73, "UTC", 0, true)));
        assertEquals(R.drawable.weather_storm, WeatherIcons.forWeather(new WeatherData(18, 95, "UTC", 0, true)));
    }

    @Test public void catalogHasUniqueCitiesAndValidZones() {
        Set<String> keys = new HashSet<>();
        Set<String> zones = new HashSet<>(Arrays.asList(TimeZone.getAvailableIDs()));
        for (City city : City.ALL) {
            assertTrue("Ciudad duplicada: " + city.key(), keys.add(city.key()));
            assertTrue(city.latitude >= -90 && city.latitude <= 90);
            assertTrue(city.longitude >= -180 && city.longitude <= 180);
            assertTrue("Zona inválida: " + city.zone, zones.contains(city.zone));
        }
    }
    @Test public void allDocumentedWmoCodesHaveSpanishDescriptions() {
        int[] codes = {0,1,2,3,45,48,51,53,55,56,57,61,63,65,66,67,71,73,75,77,80,81,82,85,86,95,96,97,99};
        for (int code : codes) assertNotEquals("Condición no disponible", WeatherData.description(code));
        assertEquals("Condición no disponible", WeatherData.description(999));
    }
    @Test public void formattingPreservesNegativeAndZeroTemperatures() {
        assertTrue(new WeatherData(-5.2, 0, "UTC", 0).temperatureText().startsWith("-5"));
        assertTrue(new WeatherData(0, 0, "UTC", 0).temperatureText().endsWith("°C"));
    }
}
