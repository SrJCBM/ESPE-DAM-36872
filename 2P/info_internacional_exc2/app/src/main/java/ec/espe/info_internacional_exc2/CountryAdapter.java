package ec.espe.info_internacional_exc2;

import android.content.Context;
import android.widget.ArrayAdapter;
import android.widget.Filter;
import java.util.ArrayList;
import java.util.List;

/** Filtrado local sin distinguir tildes: Mexico encuentra México y BR encuentra Brasil. */
final class CountryAdapter extends ArrayAdapter<Country> {
    private List<Country> visible = Country.all();
    CountryAdapter(Context context) { super(context, R.layout.dropdown_item); }
    @Override public int getCount() { return visible.size(); }
    @Override public Country getItem(int position) { return visible.get(position); }
    private final Filter filter = new Filter() {
        @Override protected FilterResults performFiltering(CharSequence constraint) {
            String query = SearchText.normalize(constraint == null ? "" : constraint.toString());
            ArrayList<Country> found = new ArrayList<>();
            for (Country item : Country.all()) {
                if (SearchText.normalize(item.name).contains(query)
                        || item.code.toLowerCase(java.util.Locale.ROOT).equals(query)) found.add(item);
            }
            FilterResults result = new FilterResults();
            result.values = found; result.count = found.size();
            return result;
        }
        @Override protected void publishResults(CharSequence constraint, FilterResults results) {
            @SuppressWarnings("unchecked") List<Country> found = (List<Country>) results.values;
            visible = found;
            notifyDataSetChanged();
        }
    };
    @Override public Filter getFilter() { return filter; }
}
