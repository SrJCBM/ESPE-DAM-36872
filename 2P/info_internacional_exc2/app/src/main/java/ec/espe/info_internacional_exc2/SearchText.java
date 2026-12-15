package ec.espe.info_internacional_exc2;

import java.text.Normalizer;
import java.util.Locale;

final class SearchText {
    private SearchText() { }
    static String normalize(String value) {
        return Normalizer.normalize(value.trim(), Normalizer.Form.NFD)
                .replaceAll("\\p{M}+", "").toLowerCase(Locale.ROOT);
    }
}
