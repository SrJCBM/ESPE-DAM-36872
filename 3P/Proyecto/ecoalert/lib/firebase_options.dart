import 'package:firebase_core/firebase_core.dart';

import 'core/config/firebase_config.dart';

/// Configuración pública de la app. El acceso lo limitan las reglas.
abstract final class DefaultFirebaseOptions {
  static const android = FirebaseConfig.usesEmulator ? _emulator : _ecoAlert;

  static const _ecoAlert = FirebaseOptions(
    apiKey: 'AIzaSyCdLpXdAlM201vv0eCkAa6GYw272-nQ7hk',
    appId: '1:403148441192:android:9edcd1c893b4bd68b8dddd',
    messagingSenderId: '403148441192',
    projectId: 'ecoalert-f38a7',
  );

  /// Proyecto de demostración para los emuladores locales.
  static const _emulator = FirebaseOptions(
    apiKey: 'demo',
    appId: '1:1:android:1',
    messagingSenderId: '1',
    projectId: 'demo-ecoalert',
  );
}
