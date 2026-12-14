package ec.espe.inventario;

import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.widget.RemoteViews;

public class InventoryWidget extends AppWidgetProvider {
    private static final String ADD = "ec.espe.inventario.ADD_UNIT";
    private static final String REMOVE = "ec.espe.inventario.REMOVE_UNIT";

    @Override
    public void onUpdate(Context context, AppWidgetManager manager, int[] ids) {
        render(context, manager, ids);
    }

    @Override
    public void onReceive(Context context, Intent intent) {
        String action = intent.getAction();
        if (ADD.equals(action)) {
            adjust(context, 1);
        } else if (REMOVE.equals(action)) {
            adjust(context, -1);
        } else {
            super.onReceive(context, intent);
        }
    }

    static void adjust(Context context, int delta) {
        InventoryStore.adjust(context, delta);
        AppWidgetManager manager = AppWidgetManager.getInstance(context);
        int[] ids = manager.getAppWidgetIds(new ComponentName(context, InventoryWidget.class));
        render(context, manager, ids);
    }

    private static void render(Context context, AppWidgetManager manager, int[] ids) {
        if (ids.length == 0) {
            return;
        }
        RemoteViews views = new RemoteViews(context.getPackageName(), R.layout.inventory_card);
        views.setTextViewText(R.id.quantity, Integer.toString(InventoryStore.read(context)));
        views.setOnClickPendingIntent(R.id.add, buttonAction(context, ADD));
        views.setOnClickPendingIntent(R.id.remove, buttonAction(context, REMOVE));
        manager.updateAppWidget(ids, views);
    }

    private static PendingIntent buttonAction(Context context, String action) {
        Intent intent = new Intent(context, InventoryWidget.class).setAction(action);
        return PendingIntent.getBroadcast(context, 0, intent, PendingIntent.FLAG_IMMUTABLE);
    }
}
