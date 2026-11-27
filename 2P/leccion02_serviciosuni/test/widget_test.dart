import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leccion02_serviciosuni/data/datasources/reserva_local_datasource.dart';
import 'package:leccion02_serviciosuni/data/repositories/reserva_repository_impl.dart';
import 'package:leccion02_serviciosuni/domain/entities/reserva.dart';
import 'package:leccion02_serviciosuni/domain/entities/servicio.dart';
import 'package:leccion02_serviciosuni/domain/repositories/reserva_repository.dart';
import 'package:leccion02_serviciosuni/domain/repositories/servicio_repository.dart';
import 'package:leccion02_serviciosuni/main.dart';
import 'package:leccion02_serviciosuni/presentation/viewmodels/reserva_viewmodel.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('service card opens reservation with selected service', (
    tester,
  ) async {
    _setTestViewport(tester);
    await tester.pumpWidget(
      ServiciosUniversitariosApp(
        reservaRepository: _MemoryReservaRepository(),
        servicioRepository: _MemoryServicioRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cafetería'), findsOneWidget);
    expect(find.text('Biblioteca'), findsOneWidget);
    expect(find.byType(GridView), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsOneWidget);

    await tester.tap(find.text('Biblioteca'));
    await tester.pumpAndSettle();

    expect(find.text('Biblioteca'), findsOneWidget);
    expect(find.text('Nueva reserva'), findsOneWidget);
    expect(find.text('Seleccionar fecha'), findsOneWidget);
    expect(find.text('Seleccionar hora'), findsOneWidget);
  });

  testWidgets('service grid does not overflow on a narrow screen', (
    tester,
  ) async {
    _setTestViewport(tester, size: const Size(320, 700));

    await tester.pumpWidget(
      ServiciosUniversitariosApp(
        reservaRepository: _MemoryReservaRepository(),
        servicioRepository: _MemoryServicioRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('profile displays student and academic information', (
    tester,
  ) async {
    _setTestViewport(tester);
    await tester.pumpWidget(
      ServiciosUniversitariosApp(
        reservaRepository: _MemoryReservaRepository(),
        servicioRepository: _MemoryServicioRepository(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Julio Blacio'), findsOneWidget);
    expect(find.text('Fuerzas Armadas ESÉ'), findsOneWidget);
    expect(find.text('2024-2028'), findsOneWidget);
  });

  testWidgets('date and time selection saves multiple reservations', (
    tester,
  ) async {
    _setTestViewport(tester);
    await tester.pumpWidget(
      ServiciosUniversitariosApp(
        reservaRepository: _MemoryReservaRepository(),
        servicioRepository: _MemoryServicioRepository(),
      ),
    );
    await tester.pumpAndSettle();
    await _guardarReservaDesdeInicio(tester, 'Cafetería');
    await _guardarReservaDesdeInicio(tester, 'Biblioteca');

    await tester.tap(find.text('Reservas'));
    await tester.pumpAndSettle();
    expect(find.text('Cafetería'), findsOneWidget);
    expect(find.text('Biblioteca'), findsOneWidget);
  });

  test('multiple reservations are restored from SharedPreferences', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final repository = ReservaRepositoryImpl(
      ReservaLocalDataSource(preferences),
    );
    final viewModel = ReservaViewModel(repository);
    final fecha = DateTime(2026, 12, 4);

    expect(
      await viewModel.guardar(
        servicio: 'Biblioteca',
        fecha: fecha,
        hora: '10:30',
      ),
      isTrue,
    );
    expect(
      await viewModel.guardar(
        servicio: 'Cafetería',
        fecha: DateTime(2026, 12, 5),
        hora: '12:00',
      ),
      isTrue,
    );

    final restoredViewModel = ReservaViewModel(repository);
    await restoredViewModel.cargarReservas();

    expect(restoredViewModel.reservas, hasLength(2));
    expect(restoredViewModel.reservas[0].servicio, 'Biblioteca');
    expect(restoredViewModel.reservas[0].fecha, fecha);
    expect(restoredViewModel.reservas[0].hora, '10:30');
    expect(restoredViewModel.reservas[1].servicio, 'Cafetería');
    expect(restoredViewModel.reservas[1].hora, '12:00');
  });

  test('previous single reservation is migrated to the list format', () async {
    SharedPreferences.setMockInitialValues({
      'reserva_servicio': 'Transporte',
      'reserva_fecha': '2026-12-04T00:00:00.000',
      'reserva_hora': '08:15',
    });
    final preferences = await SharedPreferences.getInstance();
    final repository = ReservaRepositoryImpl(
      ReservaLocalDataSource(preferences),
    );

    final reservas = await repository.obtenerReservas();

    expect(reservas, hasLength(1));
    expect(reservas.single.servicio, 'Transporte');
    expect(preferences.getString('reservas'), isNotNull);
    expect(preferences.containsKey('reserva_servicio'), isFalse);
  });
}

Future<void> _guardarReservaDesdeInicio(
  WidgetTester tester,
  String servicio,
) async {
  await tester.ensureVisible(find.text(servicio));
  await tester.pumpAndSettle();
  await tester.tap(find.text(servicio));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Seleccionar fecha'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('ACEPTAR'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Seleccionar hora'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('ACEPTAR'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Guardar reserva'));
  await tester.pumpAndSettle();
}

void _setTestViewport(WidgetTester tester, {Size size = const Size(360, 800)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

class _MemoryReservaRepository implements ReservaRepository {
  final List<Reserva> _reservas = [];

  @override
  Future<List<Reserva>> obtenerReservas() async => List.unmodifiable(_reservas);

  @override
  Future<void> guardarReserva(Reserva reserva) async {
    _reservas.add(reserva);
  }
}

class _MemoryServicioRepository implements ServicioRepository {
  @override
  Future<List<Servicio>> obtenerServicios() async => const [
    Servicio(nombre: 'Biblioteca'),
    Servicio(nombre: 'Cafetería'),
    Servicio(nombre: 'Laboratorios'),
    Servicio(nombre: 'Transporte'),
    Servicio(nombre: 'Bienestar Estudiantil'),
    Servicio(nombre: 'Soporte Técnico'),
  ];
}
