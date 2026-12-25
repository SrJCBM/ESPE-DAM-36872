import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'core/config/firebase_config.dart';
import 'data/datasources/device/litert_waste_detector.dart';
import 'data/datasources/local/report_local_data_source.dart';
import 'data/datasources/remote/geocoding_api.dart';
import 'data/datasources/remote/report_remote_data_source.dart';
import 'data/datasources/remote/server_api.dart';
import 'data/repositories/device_location_repository.dart';
import 'data/repositories/firebase_auth_repository.dart';
import 'data/repositories/firebase_notification_repository.dart';
import 'data/repositories/report_repository_impl.dart';
import 'data/repositories/shared_preferences_repository.dart';
import 'domain/repositories/location_repository.dart';
import 'domain/repositories/report_repository.dart';
import 'domain/repositories/waste_detector.dart';
import 'firebase_options.dart';
import 'presentation/eco_alert_app.dart';
import 'presentation/viewmodels/auth_view_model.dart';
import 'presentation/viewmodels/notifications_view_model.dart';
import 'presentation/viewmodels/reports_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  // La tipografía viaja en la app: funciona sin conexión.
  GoogleFonts.config.allowRuntimeFetching = false;
  await Firebase.initializeApp(options: DefaultFirebaseOptions.android);
  if (FirebaseConfig.usesEmulator) {
    await FirebaseAuth.instance.useAuthEmulator(
      FirebaseConfig.emulatorHost,
      9099,
    );
    FirebaseFirestore.instance.useFirestoreEmulator(
      FirebaseConfig.emulatorHost,
      8080,
    );
  }

  final firestore = FirebaseFirestore.instance;
  final connectivity = Connectivity();
  bool isOnline(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);

  final preferences = SharedPreferencesRepository(
    await SharedPreferences.getInstance(),
  );
  final local = await ReportLocalDataSource.open(
    p.join(await getDatabasesPath(), 'ecoalert.db'),
  );
  final documents = await getApplicationDocumentsDirectory();
  final cache = await getApplicationCacheDirectory();
  final locations = DeviceLocationRepository(GeocodingApi());
  final reports = ReportRepositoryImpl(
    remote: ReportRemoteDataSource(firestore),
    server: ServerApi(
      () async => FirebaseAuth.instance.currentUser?.getIdToken(),
    ),
    local: local,
    photoDirectory: Directory(p.join(documents.path, 'pendientes')),
    photoCache: Directory(p.join(cache.path, 'fotos')),
    isOnline: () async => isOnline(await connectivity.checkConnectivity()),
    describePlace: locations.describe,
  );
  final notifications = FirebaseNotificationRepository(
    firestore: firestore,
    messaging: FirebaseMessaging.instance,
    local: FlutterLocalNotificationsPlugin(),
  );
  await notifications.initialize();

  runApp(
    MultiProvider(
      providers: [
        Provider<ReportRepository>.value(value: reports),
        Provider<LocationRepository>.value(value: locations),
        Provider<WasteDetector>(
          create: (_) => LiteRtWasteDetector(),
          dispose: (_, detector) => detector.dispose(),
        ),
        ChangeNotifierProvider(
          create: (_) => AuthViewModel(
            FirebaseAuthRepository(FirebaseAuth.instance, firestore),
            preferences,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => ReportsViewModel(
            reports,
            locations,
            connectivity: connectivity.onConnectivityChanged.map(isOnline),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => NotificationsViewModel(notifications, preferences),
        ),
      ],
      child: const EcoAlertApp(),
    ),
  );
}
