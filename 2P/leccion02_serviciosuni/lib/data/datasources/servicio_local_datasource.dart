import '../models/servicio_model.dart';

class ServicioLocalDataSource {
  const ServicioLocalDataSource();

  Future<List<ServicioModel>> obtenerServicios() async {
    return const [
      ServicioModel(nombre: 'Biblioteca'),
      ServicioModel(nombre: 'Cafetería'),
      ServicioModel(nombre: 'Laboratorios'),
      ServicioModel(nombre: 'Transporte'),
      ServicioModel(nombre: 'Bienestar Estudiantil'),
      ServicioModel(nombre: 'Soporte Técnico'),
    ];
  }
}
