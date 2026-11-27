import '../../domain/entities/servicio.dart';

class ServicioModel extends Servicio {
  const ServicioModel({required super.nombre});

  factory ServicioModel.fromMap(Map<String, Object?> map) {
    final nombre = map['nombre'];
    if (nombre is! String || nombre.isEmpty) {
      throw const FormatException('El nombre del servicio no es válido.');
    }
    return ServicioModel(nombre: nombre);
  }

  Servicio toEntity() => Servicio(nombre: nombre);
}
