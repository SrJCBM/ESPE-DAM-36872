import 'dart:async';
import 'dart:typed_data';

import 'package:ecoalert/domain/entities/accumulation_level.dart';
import 'package:ecoalert/domain/entities/app_notification.dart';
import 'package:ecoalert/domain/entities/app_user.dart';
import 'package:ecoalert/domain/entities/detection.dart';
import 'package:ecoalert/domain/entities/failure.dart';
import 'package:ecoalert/domain/entities/geo_location.dart';
import 'package:ecoalert/domain/entities/place.dart';
import 'package:ecoalert/domain/entities/report.dart';
import 'package:ecoalert/domain/entities/report_status.dart';
import 'package:ecoalert/domain/entities/waste_category.dart';
import 'package:ecoalert/domain/repositories/auth_repository.dart';
import 'package:ecoalert/domain/repositories/location_repository.dart';
import 'package:ecoalert/domain/repositories/notification_repository.dart';
import 'package:ecoalert/domain/repositories/preferences_repository.dart';
import 'package:ecoalert/domain/repositories/report_repository.dart';
import 'package:ecoalert/domain/repositories/waste_detector.dart';

const quito = GeoLocation(latitude: -0.1807, longitude: -78.4678, accuracy: 4);
const citizen = AppUser(id: 'ana', name: 'Ana Paz', email: 'ana@test.ec');
const admin = AppUser(
  id: 'jefe',
  name: 'Luis Mora',
  email: 'luis@test.ec',
  role: UserRole.administrador,
);

Report buildReport({
  String id = 'r1',
  String userId = 'ana',
  String placeName = 'Parque Central',
  String sector = 'Sector Norte',
  GeoLocation location = quito,
  AccumulationLevel level = AccumulationLevel.critico,
  Set<WasteCategory> categories = const {WasteCategory.plastico},
  ReportStatus status = ReportStatus.pendiente,
  DateTime? createdAt,
  bool isSynced = true,
  bool isRejected = false,
  String? localPhotoPath,
}) {
  final date = createdAt ?? DateTime(2026, 12, 20, 9, 15);
  return Report(
    id: id,
    userId: userId,
    placeName: placeName,
    sector: sector,
    location: location,
    level: level,
    categories: categories,
    status: status,
    createdAt: date,
    updatedAt: date,
    description: 'Botellas junto al contenedor.',
    confidence: 0.9,
    history: [
      for (final step in ReportStatus.values.take(status.index + 1))
        StatusChange(status: step, at: date),
    ],
    isSynced: isSynced,
    isRejected: isRejected,
    localPhotoPath: localPhotoPath,
  );
}

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository([this.current]);

  final _changes = StreamController<AppUser?>.broadcast();
  AppUser? current;
  Failure? failure;
  final calls = <String>[];

  void emit(AppUser? user) {
    current = user;
    _changes.add(user);
  }

  @override
  Stream<AppUser?> watchUser() async* {
    yield current;
    yield* _changes.stream;
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    calls.add('signIn $email');
    if (failure != null) throw failure!;
    emit(citizen);
  }

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    calls.add('signUp $name $email');
    if (failure != null) throw failure!;
    emit(citizen);
  }

  @override
  Future<void> sendPasswordReset(String email) async =>
      calls.add('reset $email');

  @override
  Future<void> signOut() async => emit(null);
}

class FakeReportRepository implements ReportRepository {
  FakeReportRepository([List<Report> initial = const []]) : reports = initial;

  final _changes = StreamController<List<Report>>.broadcast();
  List<Report> reports;
  bool isOnline = true;
  int syncs = 0;
  final submitted = <Report>[];
  final changes = <(Report, ReportStatus, String)>[];
  final discarded = <String>[];

  void emit(List<Report> value) {
    reports = value;
    _changes.add(value);
  }

  @override
  Stream<List<Report>> watchReports(String userId) async* {
    yield reports;
    yield* _changes.stream;
  }

  @override
  String newId() => 'nuevo-${submitted.length}';

  @override
  Future<bool> submit(Report report) async {
    submitted.add(report);
    emit([report.copyWith(isSynced: isOnline), ...reports]);
    return isOnline;
  }

  @override
  Future<int> syncPending(String userId) async {
    syncs++;
    return 0;
  }

  @override
  Future<void> discard(Report report) async {
    discarded.add(report.id);
    emit([
      for (final item in reports)
        if (item.id != report.id) item,
    ]);
  }

  @override
  Future<Uint8List?> loadPhoto(Report report) async => null;

  @override
  Future<void> changeStatus({
    required Report report,
    required ReportStatus status,
    required String note,
  }) async {
    changes.add((report, status, note));
    emit([
      for (final item in reports)
        item.id == report.id
            ? item.copyWith(
                status: status,
                history: [
                  ...item.history,
                  StatusChange(status: status, at: DateTime.now(), note: note),
                ],
              )
            : item,
    ]);
  }
}

class FakeLocationRepository implements LocationRepository {
  Failure? failure;

  /// Retiene la lectura del GPS hasta completarse.
  Completer<GeoLocation>? gps;

  @override
  Future<GeoLocation> currentLocation() async {
    if (failure != null) throw failure!;
    return gps?.future ?? quito;
  }

  @override
  Future<Place> describe(GeoLocation location) async => Place(
    name: 'Av. General Rumiñahui',
    sector: 'Sector Norte',
    location: location,
  );

  @override
  Future<Place?> search(String query) async => null;

  @override
  Future<void> openSettings() async {}
}

class FakeWasteDetector implements WasteDetector {
  /// Análisis que terminan cuando la prueba lo decide.
  final photos = <String, Completer<DetectionResult>>{};

  DetectionResult result = const DetectionResult(
    detections: [
      Detection(
        category: WasteCategory.plastico,
        confidence: 0.9,
        box: BoundingBox(0.1, 0.1, 0.4, 0.5),
      ),
      Detection(
        category: WasteCategory.vidrio,
        confidence: 0.7,
        box: BoundingBox(0.5, 0.5, 0.8, 0.9),
      ),
    ],
    aspectRatio: 0.75,
  );

  @override
  Future<void> warmUp() async {}

  @override
  Future<DetectionResult> detectPhoto(String path) =>
      photos[path]?.future ?? Future.value(result);

  @override
  Future<DetectionResult?> detectFrame(CameraFrame frame) async => result;

  @override
  Future<void> dispose() async {}
}

class FakeNotificationRepository implements NotificationRepository {
  final registered = <String>{};
  final opened = StreamController<String>.broadcast();
  List<AppNotification> items = const [];
  final read = <String>[];

  @override
  Stream<List<AppNotification>> watch(String userId) => Stream.value(items);

  @override
  Future<void> register(String userId) async => registered.add(userId);

  @override
  Future<void> unregister(String userId) async => registered.remove(userId);

  @override
  Future<void> markAsRead(String userId, String notificationId) async =>
      read.add(notificationId);

  @override
  Stream<String> get openedReports => opened.stream;
}

class FakePreferences implements PreferencesRepository {
  FakePreferences({this.onboardingDone = true});

  @override
  bool onboardingDone;
  @override
  bool notificationsEnabled = true;
  @override
  String lastEmail = '';

  @override
  Future<void> completeOnboarding() async => onboardingDone = true;
  @override
  Future<void> setNotificationsEnabled(bool value) async =>
      notificationsEnabled = value;
  @override
  Future<void> setLastEmail(String value) async => lastEmail = value;
}
