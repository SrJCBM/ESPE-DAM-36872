import '../entities/reserva.dart';

abstract interface class ReservaRepository {
  Future<List<Reserva>> obtenerReservas();

  Future<void> guardarReserva(Reserva reserva);
}
