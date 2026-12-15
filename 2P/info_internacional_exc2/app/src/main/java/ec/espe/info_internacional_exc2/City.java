package ec.espe.info_internacional_exc2;

/** Catálogo local: selección disponible incluso sin internet. */
public final class City {
    public final String country, name, zone;
    public final double latitude, longitude;

    City(String country, String name, double latitude, double longitude, String zone) {
        this.country = country;
        this.name = name;
        this.latitude = latitude;
        this.longitude = longitude;
        this.zone = zone;
    }

    public String key() { return country + "/" + name; }
    @Override public String toString() { return name; }

    public static final City[] ALL = {
        new City("Ecuador", "Quito", -0.1807, -78.4678, "America/Guayaquil"),
        new City("Ecuador", "Guayaquil", -2.1709, -79.9224, "America/Guayaquil"),
        new City("Ecuador", "Cuenca", -2.9001, -79.0059, "America/Guayaquil"),
        new City("Ecuador", "Puerto Ayora", -0.7393, -90.3518, "Pacific/Galapagos"),
        new City("Colombia", "Bogotá", 4.7110, -74.0721, "America/Bogota"),
        new City("Colombia", "Medellín", 6.2442, -75.5812, "America/Bogota"),
        new City("Perú", "Lima", -12.0464, -77.0428, "America/Lima"),
        new City("Perú", "Cusco", -13.5320, -71.9675, "America/Lima"),
        new City("Argentina", "Buenos Aires", -34.6037, -58.3816, "America/Argentina/Buenos_Aires"),
        new City("Argentina", "Córdoba", -31.4201, -64.1888, "America/Argentina/Cordoba"),
        new City("México", "Ciudad de México", 19.4326, -99.1332, "America/Mexico_City"),
        new City("México", "Cancún", 21.1619, -86.8515, "America/Cancun"),
        new City("Estados Unidos", "Nueva York", 40.7128, -74.0060, "America/New_York"),
        new City("Estados Unidos", "Los Ángeles", 34.0522, -118.2437, "America/Los_Angeles"),
        new City("España", "Madrid", 40.4168, -3.7038, "Europe/Madrid"),
        new City("España", "Barcelona", 41.3874, 2.1686, "Europe/Madrid"),
        new City("Reino Unido", "Londres", 51.5074, -0.1278, "Europe/London"),
        new City("Francia", "París", 48.8566, 2.3522, "Europe/Paris"),
        new City("Japón", "Tokio", 35.6762, 139.6503, "Asia/Tokyo"),
        new City("Japón", "Osaka", 34.6937, 135.5023, "Asia/Tokyo"),
        new City("Australia", "Sídney", -33.8688, 151.2093, "Australia/Sydney"),
        new City("Australia", "Perth", -31.9505, 115.8605, "Australia/Perth")
    };
}
