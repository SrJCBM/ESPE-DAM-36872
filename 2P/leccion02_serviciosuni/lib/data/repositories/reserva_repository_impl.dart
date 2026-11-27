import '../../domain/entities/reserva.dart';
import '../../domain/repositories/reserva_repository.dart';
import '../datasources/reserva_local_datasource.dart';

class ReservaRepositoryImpl implements ReservaRepository {
  const ReservaRepositoryImpl(this._localDataSource);

  final ReservaLocalDataSource _localDataSource;

  @override
  Future<List<Reserva>> obtenerReservas() => _localDataSource.obtenerReservas();

  @override
  Future<void> guardarReserva(Reserva reserva) =>
      _localDataSource.guardarReserva(reserva);
}
