class Reserva {
  const Reserva({
    required this.servicio,
    required this.fecha,
    required this.hora,
  });

  final String servicio;
  final DateTime fecha;
  final String hora;
}
