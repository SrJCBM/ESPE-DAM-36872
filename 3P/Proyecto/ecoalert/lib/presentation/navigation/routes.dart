abstract final class Routes {
  static const splash = '/';
  static const onboarding = '/bienvenida';
  static const login = '/ingreso';
  static const register = '/ingreso/registro';
  static const map = '/mapa';
  static const reports = '/reportes';
  static const sectors = '/sectores';
  static const profile = '/perfil';
  static const capture = '/captura';
  static const confirm = '/captura/confirmar';
  static const notifications = '/avisos';

  static String report(String id) => '/reporte/$id';
}
