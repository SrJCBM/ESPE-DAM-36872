/// Categorías de residuos que reconoce EcoAlert.
enum WasteCategory {
  plastico('Plástico'),
  papel('Papel'),
  vidrio('Vidrio'),
  organico('Orgánico'),
  otros('Otros');

  const WasteCategory(this.label);

  final String label;

  static WasteCategory fromName(String? name) => values.firstWhere(
    (value) => value.name == name,
    orElse: () => WasteCategory.otros,
  );
}
