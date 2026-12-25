import 'package:ecoalert/core/theme/app_theme.dart';
import 'package:ecoalert/domain/repositories/location_repository.dart';
import 'package:ecoalert/domain/repositories/report_repository.dart';
import 'package:ecoalert/domain/repositories/waste_detector.dart';
import 'package:ecoalert/presentation/eco_alert_app.dart';
import 'package:ecoalert/presentation/viewmodels/auth_view_model.dart';
import 'package:ecoalert/presentation/viewmodels/notifications_view_model.dart';
import 'package:ecoalert/presentation/viewmodels/reports_view_model.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'fakes.dart';

/// Aplicación completa sobre repositorios en memoria.
class AppHarness {
  AppHarness({
    FakeAuthRepository? auth,
    FakeReportRepository? reports,
    FakePreferences? preferences,
  }) : auth = auth ?? FakeAuthRepository(citizen),
       reports = reports ?? FakeReportRepository(),
       preferences = preferences ?? FakePreferences();

  final FakeAuthRepository auth;
  final FakeReportRepository reports;
  final FakePreferences preferences;
  final locations = FakeLocationRepository();
  final notifications = FakeNotificationRepository();

  Future<void> pump(WidgetTester tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    // Carga la tipografía incluida para medir los textos con su ancho real.
    await tester.runAsync(() async {
      AppTheme.light;
      await GoogleFonts.pendingFonts();
    });
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<ReportRepository>.value(value: reports),
          Provider<LocationRepository>.value(value: locations),
          Provider<WasteDetector>(create: (_) => FakeWasteDetector()),
          ChangeNotifierProvider(
            create: (_) => AuthViewModel(auth, preferences),
          ),
          ChangeNotifierProvider(
            create: (_) => ReportsViewModel(reports, locations),
          ),
          ChangeNotifierProvider(
            create: (_) => NotificationsViewModel(notifications, preferences),
          ),
        ],
        child: const EcoAlertApp(),
      ),
    );
    await settle(tester);
  }

  /// Avanza las animaciones sin esperar los indicadores continuos.
  static Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
}
