import '../entities/reserva.dart';
import '../repositories/reserva_repository.dart';

class ObtenerReservas {
  const ObtenerReservas(this._repository);

  final ReservaRepository _repository;

  Future<List<Reserva>> call() => _repository.obtenerReservas();
}
