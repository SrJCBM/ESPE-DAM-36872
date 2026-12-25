/// Nivel de acumulación declarado por el ciudadano.
enum AccumulationLevel {
  bajo('Bajo'),
  medio('Medio'),
  critico('Crítico');

  const AccumulationLevel(this.label);

  final String label;

  static AccumulationLevel fromName(String? name) => values.firstWhere(
    (value) => value.name == name,
    orElse: () => AccumulationLevel.medio,
  );
}
