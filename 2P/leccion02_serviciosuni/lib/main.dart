import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/datasources/reserva_local_datasource.dart';
import 'data/datasources/servicio_local_datasource.dart';
import 'data/repositories/reserva_repository_impl.dart';
import 'data/repositories/servicio_repository_impl.dart';
import 'domain/repositories/reserva_repository.dart';
import 'domain/repositories/servicio_repository.dart';
import 'presentation/routes/app_routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final reservaRepository = ReservaRepositoryImpl(
    ReservaLocalDataSource(preferences),
  );
  final servicioRepository = ServicioRepositoryImpl(
    const ServicioLocalDataSource(),
  );
  runApp(
    ServiciosUniversitariosApp(
      reservaRepository: reservaRepository,
      servicioRepository: servicioRepository,
    ),
  );
}

class ServiciosUniversitariosApp extends StatelessWidget {
  const ServiciosUniversitariosApp({
    super.key,
    required this.reservaRepository,
    required this.servicioRepository,
  });

  final ReservaRepository reservaRepository;
  final ServicioRepository servicioRepository;

  @override
  Widget build(BuildContext context) {
    return AppRoutes.buildApp(
      reservaRepository: reservaRepository,
      servicioRepository: servicioRepository,
    );
  }
}
