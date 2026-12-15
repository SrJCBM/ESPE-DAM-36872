package ec.espe.info_internacional_exc2;

import android.content.Context;
import android.widget.ArrayAdapter;
import android.widget.Filter;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

/** La API ya filtra los resultados; no volver a filtrarlos por el texto de la región. */
final class CitySuggestionsAdapter extends ArrayAdapter<City> {
    private volatile List<City> items = Collections.emptyList();
    CitySuggestionsAdapter(Context context) { super(context, R.layout.dropdown_city_item); }
    void replace(List<City> cities) {
        items = Collections.unmodifiableList(new ArrayList<>(cities));
        notifyDataSetChanged();
    }
    @Override public int getCount() { return items.size(); }
    @Override public City getItem(int position) { return items.get(position); }
    @Override public android.view.View getView(int position, android.view.View recycled, android.view.ViewGroup parent) {
        android.view.View view = super.getView(position, recycled, parent);
        view.setTag(getItem(position));
        return view;
    }
    @Override public android.view.View getDropDownView(int position, android.view.View recycled, android.view.ViewGroup parent) {
        android.view.View view = super.getDropDownView(position, recycled, parent);
        view.setTag(getItem(position));
        return view;
    }
    private final Filter filter = new Filter() {
        @Override protected FilterResults performFiltering(CharSequence constraint) {
            FilterResults result = new FilterResults();
            result.count = items.size(); result.values = items;
            return result;
        }
        @Override protected void publishResults(CharSequence constraint, FilterResults results) {
            // Una tarea antigua de AutoCompleteTextView no puede reemplazar la respuesta nueva.
            notifyDataSetChanged();
        }
    };
    @Override public Filter getFilter() { return filter; }
}
