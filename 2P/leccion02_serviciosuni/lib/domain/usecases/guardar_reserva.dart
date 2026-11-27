import '../entities/reserva.dart';
import '../repositories/reserva_repository.dart';

class GuardarReserva {
  const GuardarReserva(this._repository);

  final ReservaRepository _repository;

  Future<void> call(Reserva reserva) => _repository.guardarReserva(reserva);
}
