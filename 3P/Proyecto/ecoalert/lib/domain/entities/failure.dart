/// Error esperado, con un mensaje listo para mostrarse al usuario.
class Failure implements Exception {
  const Failure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// La operación necesita conexión y el dispositivo no la tiene.
class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message = 'No hay conexión. Revisa tu red e inténtalo de nuevo.',
  ]);
}

/// El usuario negó un permiso o apagó el sensor correspondiente.
class PermissionFailure extends Failure {
  const PermissionFailure(super.message, {this.openSettings = false});

  /// Indica que el permiso solo se puede conceder desde los ajustes.
  final bool openSettings;
}
