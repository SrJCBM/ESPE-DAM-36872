package ec.espe.inventario;

import android.appwidget.AppWidgetManager;
import android.content.ComponentName;
import android.os.Build;
import android.os.Bundle;
import android.widget.TextView;
import android.widget.Toast;

import androidx.activity.EdgeToEdge;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;

public class MainActivity extends AppCompatActivity {
    private TextView quantity;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        EdgeToEdge.enable(this);
        setContentView(R.layout.activity_main);
        ViewCompat.setOnApplyWindowInsetsListener(findViewById(R.id.main), (view, insets) -> {
            Insets systemBars = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            view.setPadding(systemBars.left, systemBars.top, systemBars.right, systemBars.bottom);
            return insets;
        });

        quantity = findViewById(R.id.quantity);
        findViewById(R.id.add).setOnClickListener(view -> adjust(1));
        findViewById(R.id.remove).setOnClickListener(view -> adjust(-1));
        findViewById(R.id.pin).setOnClickListener(view -> pinWidget());
    }

    @Override
    protected void onResume() {
        super.onResume();
        refreshQuantity();
    }

    private void adjust(int delta) {
        InventoryWidget.adjust(this, delta);
        refreshQuantity();
    }

    private void refreshQuantity() {
        quantity.setText(Integer.toString(InventoryStore.read(this)));
    }

    private void pinWidget() {
        AppWidgetManager manager = AppWidgetManager.getInstance(this);
        ComponentName provider = new ComponentName(this, InventoryWidget.class);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
                && manager.isRequestPinAppWidgetSupported()
                && manager.requestPinAppWidget(provider, null, null)) {
            return;
        }
        Toast.makeText(this, R.string.widget_manual, Toast.LENGTH_LONG).show();
    }
}
