/// Textos de fecha y distancia que muestra la interfaz.
abstract final class Formatters {
  static const _months = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun', //
    'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
  ];

  static String relative(DateTime date, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final elapsed = reference.difference(date);
    if (elapsed.inMinutes < 1) return 'Ahora';
    if (elapsed.inMinutes < 60) return 'Hace ${elapsed.inMinutes} min';
    final today = DateTime(reference.year, reference.month, reference.day);
    final day = DateTime(date.year, date.month, date.day);
    final days = (today.difference(day).inHours / 24).round();
    return switch (days) {
      0 => 'Hoy ${time(date)}',
      1 => 'Ayer ${time(date)}',
      _ => dateTime(date),
    };
  }

  static String dateTime(DateTime date) =>
      '${date.day} ${_months[date.month - 1]} ${date.year}, ${time(date)}';

  static String time(DateTime date) =>
      '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';

  static String distance(double meters) => meters < 1000
      ? '${meters.round()} m'
      : '${(meters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';

  static String percent(double ratio) => '${(ratio * 100).round()} %';

  static String count(int value, String singular, String plural) =>
      '$value ${value == 1 ? singular : plural}';
}
