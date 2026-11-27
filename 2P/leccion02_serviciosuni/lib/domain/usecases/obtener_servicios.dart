import '../entities/servicio.dart';
import '../repositories/servicio_repository.dart';

class ObtenerServicios {
  const ObtenerServicios(this._repository);

  final ServicioRepository _repository;

  Future<List<Servicio>> call() => _repository.obtenerServicios();
}
