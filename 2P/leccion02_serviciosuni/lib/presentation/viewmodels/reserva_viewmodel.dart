import 'package:flutter/foundation.dart';

import '../../domain/entities/reserva.dart';
import '../../domain/repositories/reserva_repository.dart';
import '../../domain/usecases/guardar_reserva.dart';
import '../../domain/usecases/obtener_reservas.dart';

class ReservaViewModel extends ChangeNotifier {
  ReservaViewModel(ReservaRepository repository)
    : _obtenerReservas = ObtenerReservas(repository),
      _guardarReserva = GuardarReserva(repository);

  final ObtenerReservas _obtenerReservas;
  final GuardarReserva _guardarReserva;

  List<Reserva> _reservas = [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  List<Reserva> get reservas => List.unmodifiable(_reservas);
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  Future<void> cargarReservas() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _reservas = await _obtenerReservas();
    } catch (error) {
      _errorMessage = 'No se pudieron cargar las reservas: $error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> guardar({
    required String servicio,
    required DateTime fecha,
    required String hora,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final nuevaReserva = Reserva(
        servicio: servicio,
        fecha: fecha,
        hora: hora,
      );
      await _guardarReserva(nuevaReserva);
      _reservas = await _obtenerReservas();
      return true;
    } catch (error) {
      _errorMessage = 'No se pudo guardar la reserva: $error';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
