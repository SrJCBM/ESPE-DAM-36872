/// Recorrido completo contra los emuladores de Firebase.
///
/// flutter test integration_test --dart-define=EMULADOR=10.0.2.2
library;

import 'package:ecoalert/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

/// Espera un elemento sin depender de que terminen las animaciones.
Future<void> waitFor(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 40),
}) async {
  final watch = Stopwatch()..start();
  while (finder.evaluate().isEmpty) {
    if (watch.elapsed > timeout) fail('No apareció: $finder');
    await tester.pump(const Duration(milliseconds: 200));
  }
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('registro, foto, detección, ubicación y envío', (tester) async {
    await app.main();
    await waitFor(tester, find.byKey(const Key('empezar')));
    await tester.tap(find.byKey(const Key('empezar')));
    await waitFor(tester, find.text('Crear una cuenta'));
    await tester.tap(find.text('Crear una cuenta'));
    await waitFor(tester, find.byKey(const Key('registrar')));

    final email =
        'prueba${DateTime.now().millisecondsSinceEpoch}@ecoalert.test';
    final fields = find.byType(TextFormField);
    for (final (index, value) in [
      'Persona Prueba',
      email,
      'EcoAlert2026',
      'EcoAlert2026',
    ].indexed) {
      await tester.enterText(fields.at(index), value);
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.ensureVisible(find.byKey(const Key('registrar')));
    await tester.tap(find.byKey(const Key('registrar')));
    await waitFor(tester, find.text('Puntos críticos'));

    await tester.tap(find.byKey(const Key('capturar')));
    await waitFor(tester, find.textContaining('GPS activo'));
    await tester.tap(find.bySemanticsLabel('Tomar foto'));
    await waitFor(tester, find.byType(FilterChip));
    // La escena virtual no contiene basura: la categoría se elige a mano.
    final glass = find.widgetWithText(FilterChip, 'Vidrio');
    if (!tester.widget<FilterChip>(glass).selected) await tester.tap(glass);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('continuar')));

    await waitFor(tester, find.text('Ubicación automática'));
    await tester.tap(find.byKey(const Key('nivel-critico')));
    await tester.enterText(
      find.byKey(const Key('descripcion')),
      'Reporte de la prueba de integración.',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.ensureVisible(find.byKey(const Key('enviar')));
    await tester.tap(find.byKey(const Key('enviar')));
    await waitFor(tester, find.text('Reporte enviado'));

    await tester.tap(find.byKey(const Key('seguimiento')));
    await waitFor(tester, find.text('Mis reportes'));
    expect(find.text('Todos (1)'), findsOneWidget);
    expect(find.text('Pendiente (1)'), findsOneWidget);
  });
}
