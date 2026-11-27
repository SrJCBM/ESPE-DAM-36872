import '../entities/servicio.dart';

abstract interface class ServicioRepository {
  Future<List<Servicio>> obtenerServicios();
}
