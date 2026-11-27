import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/reserva.dart';

class ReservaLocalDataSource {
  const ReservaLocalDataSource(this._preferences);

  static const _reservasKey = 'reservas';
  static const _servicioAnteriorKey = 'reserva_servicio';
  static const _fechaAnteriorKey = 'reserva_fecha';
  static const _horaAnteriorKey = 'reserva_hora';

  final SharedPreferences _preferences;

  Future<List<Reserva>> obtenerReservas() async {
    final reservasJson = _preferences.getString(_reservasKey);
    if (reservasJson != null) {
      final decoded = jsonDecode(reservasJson);
      if (decoded is! List) {
        throw const FormatException('La lista de reservas no es válida.');
      }
      return decoded.map(_reservaDesdeJson).toList();
    }

    final servicio = _preferences.getString(_servicioAnteriorKey);
    final fecha = _preferences.getString(_fechaAnteriorKey);
    final hora = _preferences.getString(_horaAnteriorKey);
    if (servicio == null && fecha == null && hora == null) {
      return [];
    }

    if (servicio == null || fecha == null || hora == null) {
      throw const FormatException('La reserva anterior está incompleta.');
    }

    final fechaParseada = DateTime.tryParse(fecha);
    if (fechaParseada == null) {
      throw const FormatException(
        'La fecha de la reserva anterior no es válida.',
      );
    }

    final reservaAnterior = Reserva(
      servicio: servicio,
      fecha: fechaParseada,
      hora: hora,
    );
    await _guardarReservas([reservaAnterior]);
    await _preferences.remove(_servicioAnteriorKey);
    await _preferences.remove(_fechaAnteriorKey);
    await _preferences.remove(_horaAnteriorKey);
    return [reservaAnterior];
  }

  Future<void> guardarReserva(Reserva reserva) async {
    final reservas = await obtenerReservas();
    reservas.add(reserva);
    await _guardarReservas(reservas);
  }

  Future<void> _guardarReservas(List<Reserva> reservas) async {
    final datos = reservas
        .map(
          (reserva) => {
            'servicio': reserva.servicio,
            'fecha': reserva.fecha.toIso8601String(),
            'hora': reserva.hora,
          },
        )
        .toList();
    final guardado = await _preferences.setString(
      _reservasKey,
      jsonEncode(datos),
    );
    if (!guardado) {
      throw StateError('No se pudieron guardar las reservas localmente.');
    }
  }

  Reserva _reservaDesdeJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Una reserva guardada no es válida.');
    }

    final servicio = value['servicio'];
    final fecha = value['fecha'];
    final hora = value['hora'];
    if (servicio is! String ||
        servicio.isEmpty ||
        fecha is! String ||
        hora is! String) {
      throw const FormatException('Una reserva guardada está incompleta.');
    }

    final fechaParseada = DateTime.tryParse(fecha);
    if (fechaParseada == null) {
      throw const FormatException(
        'Una fecha de reserva guardada no es válida.',
      );
    }

    return Reserva(servicio: servicio, fecha: fechaParseada, hora: hora);
  }
}
