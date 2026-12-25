import 'firebase_config.dart';

/// Dirección del servidor de fotografías y avisos, publicado en Neon.
abstract final class ServerConfig {
  static const _cloud =
      'https://br-lively-band-blqnqo6o-ecoalert.compute.c-17.us-east-1.aws.neon.tech';

  /// Con los emuladores se usa `functions/scripts/local-server.js`.
  static const baseUrl = FirebaseConfig.usesEmulator
      ? 'http://${FirebaseConfig.emulatorHost}:8787'
      : _cloud;
}
