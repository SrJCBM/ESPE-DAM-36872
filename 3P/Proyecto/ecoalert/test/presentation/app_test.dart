import 'package:ecoalert/domain/entities/app_notification.dart';
import 'package:ecoalert/domain/entities/app_user.dart';
import 'package:ecoalert/domain/entities/failure.dart';
import 'package:ecoalert/domain/entities/geo_location.dart';
import 'package:ecoalert/domain/entities/report_status.dart';
import 'package:ecoalert/presentation/views/pick_location_view.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';

void main() {
  testWidgets('la primera vez muestra la bienvenida y luego el acceso', (
    tester,
  ) async {
    await AppHarness(
      auth: FakeAuthRepository(),
      preferences: FakePreferences(onboardingDone: false),
    ).pump(tester);
    expect(find.textContaining('cuatro pasos'), findsOneWidget);
    await tester.tap(find.byKey(const Key('empezar')));
    await AppHarness.settle(tester);
    expect(find.text('Hola de nuevo'), findsOneWidget);
  });

  testWidgets('el acceso valida, informa errores y abre el mapa', (
    tester,
  ) async {
    final harness = AppHarness(auth: FakeAuthRepository());
    await harness.pump(tester);
    await tester.tap(find.byKey(const Key('ingresar')));
    await AppHarness.settle(tester);
    expect(find.text('Escribe tu correo'), findsOneWidget);
    expect(harness.auth.calls, isEmpty);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'ana@test.ec');
    await tester.enterText(fields.at(1), 'Basura2026');
    harness.auth.failure = const Failure(
      'El correo o la contraseña no coinciden.',
    );
    await tester.tap(find.byKey(const Key('ingresar')));
    await AppHarness.settle(tester);
    expect(find.textContaining('no coinciden'), findsOneWidget);

    harness.auth.failure = null;
    await tester.tap(find.byKey(const Key('ingresar')));
    await AppHarness.settle(tester);
    expect(find.text('Puntos críticos'), findsOneWidget);
    expect(harness.preferences.lastEmail, 'ana@test.ec');
    expect(harness.notifications.registered, {'ana'});
  });

  testWidgets('el registro exige que las contraseñas coincidan', (
    tester,
  ) async {
    final harness = AppHarness(auth: FakeAuthRepository());
    await harness.pump(tester);
    await tester.tap(find.text('Crear una cuenta'));
    await AppHarness.settle(tester);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Ana Paz');
    await tester.enterText(fields.at(1), 'ana@test.ec');
    await tester.enterText(fields.at(2), 'Basura2026');
    await tester.enterText(fields.at(3), 'Basura2027');
    await tester.ensureVisible(find.byKey(const Key('registrar')));
    await tester.tap(find.byKey(const Key('registrar')));
    await AppHarness.settle(tester);
    expect(find.text('Las contraseñas no coinciden'), findsOneWidget);
    expect(harness.auth.calls, isEmpty);
  });

  testWidgets('las pestañas cambian y Atrás vuelve al mapa', (tester) async {
    await AppHarness(reports: FakeReportRepository([buildReport()]))
        .pump(tester);
    await tester.tap(find.text('Sectores'));
    await AppHarness.settle(tester);
    expect(find.text('Residuos más reportados'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await AppHarness.settle(tester);
    expect(find.text('Resueltos hoy'), findsOneWidget);
  });

  testWidgets('el ciudadano ve el detalle sin poder cambiar el estado', (
    tester,
  ) async {
    await AppHarness(reports: FakeReportRepository([buildReport()]))
        .pump(tester);
    await tester.tap(find.text('Ver detalle'));
    await AppHarness.settle(tester);
    expect(find.text('Detalle del reporte'), findsOneWidget);
    expect(find.byKey(const Key('avanzar')), findsNothing);
  });

  testWidgets('el administrador avanza el estado con una nota', (tester) async {
    final harness = AppHarness(
      auth: FakeAuthRepository(admin),
      reports: FakeReportRepository([buildReport()]),
    );
    await harness.pump(tester);
    await tester.tap(find.text('Reportes'));
    await AppHarness.settle(tester);
    expect(find.text('Gestión de reportes'), findsOneWidget);
    await tester.tap(find.text('Parque Central').last);
    await AppHarness.settle(tester);
    await tester.tap(find.byKey(const Key('avanzar')));
    await AppHarness.settle(tester);
    await tester.enterText(find.byType(TextField).last, 'Cuadrilla 4');
    await tester.tap(find.text('Confirmar cambio'));
    await AppHarness.settle(tester);
    final (_, status, note) = harness.reports.changes.single;
    expect(status, ReportStatus.enAtencion);
    expect(note, 'Cuadrilla 4');
    expect(find.text('Pasar a «Resuelto»'), findsOneWidget);
  });

  testWidgets('el rol nuevo muestra la gestión sin volver a entrar', (
    tester,
  ) async {
    final harness = AppHarness(reports: FakeReportRepository([buildReport()]));
    await harness.pump(tester);
    await tester.tap(find.text('Reportes'));
    await AppHarness.settle(tester);
    expect(find.text('Gestión de reportes'), findsNothing);
    harness.auth.emit(
      AppUser(
        id: citizen.id,
        name: citizen.name,
        email: citizen.email,
        role: UserRole.administrador,
      ),
    );
    await AppHarness.settle(tester);
    expect(find.text('Gestión de reportes'), findsOneWidget);
  });

  testWidgets('un reporte rechazado se explica y se puede descartar', (
    tester,
  ) async {
    final harness = AppHarness(
      reports: FakeReportRepository([
        buildReport(isSynced: false, isRejected: true),
      ]),
    );
    await harness.pump(tester);
    await tester.tap(find.text('Reportes'));
    await AppHarness.settle(tester);
    expect(find.text('No enviado'), findsOneWidget);
    expect(find.textContaining('conexión para enviarse'), findsNothing);
    await tester.tap(find.text('Parque Central').last);
    await AppHarness.settle(tester);
    expect(find.textContaining('no aceptó'), findsOneWidget);
    await tester.tap(find.byKey(const Key('descartar')));
    await AppHarness.settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Descartar'));
    await AppHarness.settle(tester);
    expect(harness.reports.discarded, ['r1']);
    expect(find.text('Detalle del reporte'), findsNothing);
  });

  testWidgets('el mapa devuelve el punto elegido', (tester) async {
    GeoLocation? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async =>
                picked = await PickLocationView.show(context, quito),
            child: const Text('Abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await AppHarness.settle(tester);
    await tester.drag(find.byType(FlutterMap), const Offset(-120, 0));
    await AppHarness.settle(tester);
    await tester.tap(find.byKey(const Key('usar-punto')));
    await AppHarness.settle(tester);
    expect(picked!.longitude, greaterThan(quito.longitude));
    expect(picked!.latitude, closeTo(quito.latitude, 1e-4));
  });

  testWidgets('tocar un aviso abre el reporte y Atrás vuelve al mapa', (
    tester,
  ) async {
    final harness = AppHarness(reports: FakeReportRepository([buildReport()]));
    harness.notifications.items = [
      AppNotification(
        id: 'n1',
        title: 'Tu reporte está en atención',
        body: 'Av. General Rumiñahui.',
        reportId: 'r1',
        createdAt: DateTime(2026, 12, 20),
      ),
    ];
    await harness.pump(tester);
    harness.notifications.opened.add('r1');
    await AppHarness.settle(tester);
    expect(find.text('Detalle del reporte'), findsOneWidget);
    expect(harness.notifications.read, ['n1']);
    await tester.binding.handlePopRoute();
    await AppHarness.settle(tester);
    expect(find.text('Resueltos hoy'), findsOneWidget);
  });

  testWidgets('la bandeja marca el aviso como leído', (tester) async {
    final harness = AppHarness(reports: FakeReportRepository([buildReport()]));
    harness.notifications.items = [
      AppNotification(
        id: 'n1',
        title: 'Tu reporte está en atención',
        body: 'Parque Central.',
        createdAt: DateTime.now(),
        reportId: 'r1',
      ),
    ];
    await harness.pump(tester);
    await tester.tap(find.byKey(const Key('avisos')));
    await AppHarness.settle(tester);
    await tester.tap(find.text('Tu reporte está en atención'));
    await AppHarness.settle(tester);
    expect(harness.notifications.read, ['n1']);
    expect(find.text('Detalle del reporte'), findsOneWidget);
  });

  testWidgets('cerrar sesión retira el dispositivo y vuelve al acceso', (
    tester,
  ) async {
    final harness = AppHarness();
    await harness.pump(tester);
    await tester.tap(find.text('Perfil'));
    await AppHarness.settle(tester);
    await tester.tap(find.byKey(const Key('salir')));
    await AppHarness.settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Cerrar sesión'));
    await AppHarness.settle(tester);
    expect(find.text('Hola de nuevo'), findsOneWidget);
    expect(harness.notifications.registered, isEmpty);
  });

  testWidgets('la interfaz admite texto al 160 % sin desbordarse', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await AppHarness(reports: FakeReportRepository([buildReport()]))
        .pump(tester);
    for (final tab in ['Reportes', 'Sectores', 'Perfil']) {
      await tester.tap(find.text(tab).last);
      await AppHarness.settle(tester);
    }
    expect(tester.takeException(), isNull);
  });
}
