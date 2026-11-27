import '../../domain/entities/servicio.dart';
import '../../domain/repositories/servicio_repository.dart';
import '../datasources/servicio_local_datasource.dart';

class ServicioRepositoryImpl implements ServicioRepository {
  const ServicioRepositoryImpl(this._localDataSource);

  final ServicioLocalDataSource _localDataSource;

  @override
  Future<List<Servicio>> obtenerServicios() async {
    final modelos = await _localDataSource.obtenerServicios();
    return modelos.map((modelo) => modelo.toEntity()).toList();
  }
}
