import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import 'navigation/app_router.dart';
import 'navigation/routes.dart';
import 'viewmodels/auth_view_model.dart';
import 'viewmodels/notifications_view_model.dart';
import 'viewmodels/reports_view_model.dart';

/// Enlaza la sesión con los ViewModels y con la navegación.
class EcoAlertApp extends StatefulWidget {
  const EcoAlertApp({super.key});

  @override
  State<EcoAlertApp> createState() => _EcoAlertAppState();
}

class _EcoAlertAppState extends State<EcoAlertApp> {
  late final AuthViewModel _auth = context.read<AuthViewModel>();
  late final GoRouter _router = createRouter(_auth);
  StreamSubscription<String>? _opened;
  String? _pendingReport;

  @override
  void initState() {
    super.initState();
    _auth.addListener(_onSession);
    _opened = context.read<NotificationsViewModel>().openedReports.listen((id) {
      _pendingReport = id;
      _openPending();
    });
    _onSession();
  }

  void _onSession() {
    final user = _auth.user;
    context.read<ReportsViewModel>().setUser(user);
    context.read<NotificationsViewModel>().setUser(user?.id);
    _openPending();
  }

  /// Abre el reporte de un aviso sobre el mapa, para que Atrás vuelva a él.
  void _openPending() {
    final id = _pendingReport;
    if (id == null || _auth.user == null) return;
    _pendingReport = null;
    context.read<NotificationsViewModel>().openReport(id);
    // Con la app quieta no hay un cuadro pendiente: hay que pedirlo.
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (mounted) unawaited(_router.push(Routes.report(id)));
      })
      ..ensureVisualUpdate();
  }

  @override
  void dispose() {
    _auth.removeListener(_onSession);
    unawaited(_opened?.cancel());
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'EcoAlert',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    routerConfig: _router,
    locale: const Locale('es'),
    supportedLocales: const [Locale('es')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    builder: (_, child) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayOnLight,
      child: child!,
    ),
  );
}
