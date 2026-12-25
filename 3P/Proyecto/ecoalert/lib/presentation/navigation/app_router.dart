import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../domain/repositories/location_repository.dart';
import '../../domain/repositories/report_repository.dart';
import '../../domain/repositories/waste_detector.dart';
import '../viewmodels/auth_view_model.dart';
import '../viewmodels/capture_view_model.dart';
import '../viewmodels/confirm_report_view_model.dart';
import '../views/capture_view.dart';
import '../views/confirm_report_view.dart';
import '../views/login_view.dart';
import '../views/map_view.dart';
import '../views/notifications_view.dart';
import '../views/onboarding_view.dart';
import '../views/profile_view.dart';
import '../views/register_view.dart';
import '../views/report_detail_view.dart';
import '../views/reports_view.dart';
import '../views/sectors_view.dart';
import '../widgets/atoms/app_logo.dart';
import '../widgets/organisms/app_bottom_bar.dart';
import 'routes.dart';

GoRouter createRouter(AuthViewModel auth) => GoRouter(
  initialLocation: Routes.splash,
  refreshListenable: auth,
  redirect: (_, state) => redirectFor(auth, state.matchedLocation),
  routes: [
    _route(Routes.splash, (_) => const _Splash()),
    _route(Routes.onboarding, (_) => const OnboardingView()),
    _route(
      Routes.login,
      (_) => const LoginView(),
      routes: [_route('registro', (_) => const RegisterView())],
    ),
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => _Shell(shell),
      branches: [
        StatefulShellBranch(
          routes: [_route(Routes.map, (_) => const MapView())],
        ),
        StatefulShellBranch(
          routes: [_route(Routes.reports, (_) => const ReportsView())],
        ),
        StatefulShellBranch(
          routes: [_route(Routes.sectors, (_) => const SectorsView())],
        ),
        StatefulShellBranch(
          routes: [_route(Routes.profile, (_) => const ProfileView())],
        ),
      ],
    ),
    _route(
      Routes.capture,
      (_) => ChangeNotifierProvider(
        create: (context) => CaptureViewModel(
          context.read<WasteDetector>(),
          context.read<LocationRepository>(),
        ),
        child: const CaptureView(),
      ),
      routes: [
        GoRoute(
          path: 'confirmar',
          // La foto vive en memoria: sin ella se vuelve a la cámara.
          redirect: (_, state) =>
              state.extra is ReportDraft ? null : Routes.capture,
          pageBuilder: (_, state) => MaterialPage(
            key: state.pageKey,
            child: ChangeNotifierProvider(
              create: (context) => ConfirmReportViewModel(
                draft: state.extra! as ReportDraft,
                userId: context.read<AuthViewModel>().user!.id,
                locations: context.read<LocationRepository>(),
                reports: context.read<ReportRepository>(),
              )..locate(),
              child: const ConfirmReportView(),
            ),
          ),
        ),
      ],
    ),
    _route(Routes.notifications, (_) => const NotificationsView()),
    _route(
      '/reporte/:id',
      (state) => ReportDetailView(reportId: state.pathParameters['id']!),
    ),
  ],
);

/// Decide a dónde ir según la sesión; `null` conserva la ruta.
String? redirectFor(AuthViewModel auth, String location) {
  if (!auth.isReady) return location == Routes.splash ? null : Routes.splash;
  final isPublic =
      location == Routes.splash ||
      location == Routes.onboarding ||
      location.startsWith(Routes.login);
  if (auth.user != null) return isPublic ? Routes.map : null;
  if (!auth.onboardingDone) {
    return location == Routes.onboarding ? null : Routes.onboarding;
  }
  return location.startsWith(Routes.login) ? null : Routes.login;
}

GoRoute _route(
  String path,
  Widget Function(GoRouterState state) build, {
  List<RouteBase> routes = const [],
}) => GoRoute(
  path: path,
  routes: routes,
  pageBuilder: (_, state) =>
      MaterialPage(key: state.pageKey, child: build(state)),
);

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: AppLogo(size: 72, showName: false)));
}

class _Shell extends StatelessWidget {
  const _Shell(this.shell);

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) => PopScope(
    // Atrás vuelve al mapa antes de salir de la aplicación.
    canPop: shell.currentIndex == 0,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) shell.goBranch(0);
    },
    child: Scaffold(
      body: shell,
      bottomNavigationBar: AppBottomBar(
        currentIndex: shell.currentIndex,
        onSelected: (index) =>
            shell.goBranch(index, initialLocation: index == shell.currentIndex),
        onCapture: () => context.push(Routes.capture),
      ),
    ),
  );
}
