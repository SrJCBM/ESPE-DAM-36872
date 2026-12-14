package ec.espe.inventario;

import android.content.Context;
import android.content.SharedPreferences;

final class InventoryStore {
    private static final String PREFS = "inventory";
    private static final String UNITS = "units";

    private InventoryStore() {}

    static int read(Context context) {
        return preferences(context).getInt(UNITS, 0);
    }

    static void adjust(Context context, int delta) {
        int current = read(context);
        long proposed = (long) current + delta;
        int next = (int) Math.max(0L, Math.min(Integer.MAX_VALUE, proposed));
        if (next != current) {
            preferences(context).edit().putInt(UNITS, next).apply();
        }
    }

    private static SharedPreferences preferences(Context context) {
        return context.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
    }
}
