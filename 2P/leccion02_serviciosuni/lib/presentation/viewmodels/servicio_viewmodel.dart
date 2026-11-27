import 'package:flutter/foundation.dart';

import '../../domain/entities/servicio.dart';
import '../../domain/repositories/servicio_repository.dart';
import '../../domain/usecases/obtener_servicios.dart';

class ServicioViewModel extends ChangeNotifier {
  ServicioViewModel(ServicioRepository repository)
    : _obtenerServicios = ObtenerServicios(repository);

  final ObtenerServicios _obtenerServicios;

  List<Servicio> _servicios = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<Servicio> get servicios => List.unmodifiable(_servicios);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> cargarServicios() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _servicios = await _obtenerServicios();
    } catch (error) {
      _errorMessage = 'No se pudieron cargar los servicios: $error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
