/// Opciones de compilación relacionadas con Firebase.
abstract final class FirebaseConfig {
  /// `--dart-define=EMULADOR=10.0.2.2` usa los emuladores de ese equipo.
  static const emulatorHost = String.fromEnvironment('EMULADOR');

  static const usesEmulator = emulatorHost != '';
}
