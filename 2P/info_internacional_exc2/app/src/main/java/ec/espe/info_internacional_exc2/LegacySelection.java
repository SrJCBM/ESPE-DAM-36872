package ec.espe.info_internacional_exc2;

/** Migración única de selecciones de la versión anterior. No alimenta los selectores. */
final class LegacySelection {
    private LegacySelection() { }
    static City restore(String key) {
        switch (key) {
            case "Ecuador/Quito": return new City(0, "EC", "Quito", "", -0.1807, -78.4678, "America/Guayaquil");
            case "Ecuador/Guayaquil": return new City(0, "EC", "Guayaquil", "", -2.1709, -79.9224, "America/Guayaquil");
            case "Ecuador/Cuenca": return new City(0, "EC", "Cuenca", "", -2.9001, -79.0059, "America/Guayaquil");
            case "Ecuador/Puerto Ayora": return new City(0, "EC", "Puerto Ayora", "", -0.7393, -90.3518, "Pacific/Galapagos");
            case "Colombia/Bogotá": return new City(0, "CO", "Bogotá", "", 4.7110, -74.0721, "America/Bogota");
            case "Colombia/Medellín": return new City(0, "CO", "Medellín", "", 6.2442, -75.5812, "America/Bogota");
            case "Perú/Lima": return new City(0, "PE", "Lima", "", -12.0464, -77.0428, "America/Lima");
            case "Perú/Cusco": return new City(0, "PE", "Cusco", "", -13.5320, -71.9675, "America/Lima");
            case "Argentina/Buenos Aires": return new City(0, "AR", "Buenos Aires", "", -34.6037, -58.3816, "America/Argentina/Buenos_Aires");
            case "Argentina/Córdoba": return new City(0, "AR", "Córdoba", "", -31.4201, -64.1888, "America/Argentina/Cordoba");
            case "México/Ciudad de México": return new City(0, "MX", "Ciudad de México", "", 19.4326, -99.1332, "America/Mexico_City");
            case "México/Cancún": return new City(0, "MX", "Cancún", "", 21.1619, -86.8515, "America/Cancun");
            case "Estados Unidos/Nueva York": return new City(0, "US", "Nueva York", "", 40.7128, -74.0060, "America/New_York");
            case "Estados Unidos/Los Ángeles": return new City(0, "US", "Los Ángeles", "", 34.0522, -118.2437, "America/Los_Angeles");
            case "España/Madrid": return new City(0, "ES", "Madrid", "", 40.4168, -3.7038, "Europe/Madrid");
            case "España/Barcelona": return new City(0, "ES", "Barcelona", "", 41.3874, 2.1686, "Europe/Madrid");
            case "Reino Unido/Londres": return new City(0, "GB", "Londres", "", 51.5074, -0.1278, "Europe/London");
            case "Francia/París": return new City(0, "FR", "París", "", 48.8566, 2.3522, "Europe/Paris");
            case "Japón/Tokio": return new City(0, "JP", "Tokio", "", 35.6762, 139.6503, "Asia/Tokyo");
            case "Japón/Osaka": return new City(0, "JP", "Osaka", "", 34.6937, 135.5023, "Asia/Tokyo");
            case "Australia/Sídney": return new City(0, "AU", "Sídney", "", -33.8688, 151.2093, "Australia/Sydney");
            case "Australia/Perth": return new City(0, "AU", "Perth", "", -31.9505, 115.8605, "Australia/Perth");
            default: return City.initial();
        }
    }
}
