package ec.espe.info_internacional_exc2;

import java.text.Collator;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Locale;

/** Países y territorios ISO disponibles en Android, sin catálogo manual. */
public final class Country {
    private static final Locale SPANISH = Locale.forLanguageTag("es");
    public final String code, name;
    private static final List<Country> COUNTRIES = load();

    private Country(String code, String name) { this.code = code; this.name = name; }

    private static List<Country> load() {
        ArrayList<Country> countries = new ArrayList<>();
        for (String code : Locale.getISOCountries()) {
            String name = new Locale.Builder().setRegion(code).build().getDisplayCountry(SPANISH);
            if (!name.isEmpty()) countries.add(new Country(code, name));
        }
        Collator order = Collator.getInstance(SPANISH);
        countries.sort((a, b) -> order.compare(a.name, b.name));
        return Collections.unmodifiableList(countries);
    }

    public static List<Country> all() { return COUNTRIES; }
    public static Country byCode(String code) {
        for (Country country : COUNTRIES) if (country.code.equalsIgnoreCase(code)) return country;
        throw new IllegalArgumentException("Código de país desconocido: " + code);
    }
    @Override public String toString() { return name; }
}
