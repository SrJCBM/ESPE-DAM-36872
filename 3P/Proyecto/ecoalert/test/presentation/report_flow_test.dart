import 'dart:async';
import 'dart:io';

import 'package:ecoalert/domain/entities/accumulation_level.dart';
import 'package:ecoalert/domain/entities/detection.dart';
import 'package:ecoalert/domain/entities/failure.dart';
import 'package:ecoalert/domain/entities/geo_location.dart';
import 'package:ecoalert/domain/entities/waste_category.dart';
import 'package:ecoalert/presentation/viewmodels/capture_view_model.dart';
import 'package:ecoalert/presentation/viewmodels/confirm_report_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  late FakeLocationRepository locations;
  late CaptureViewModel capture;

  setUp(() {
    locations = FakeLocationRepository();
    capture = CaptureViewModel(FakeWasteDetector(), locations);
  });
  tearDown(() => capture.dispose());

  test('la foto propone categorías que se pueden corregir', () async {
    await capture.start();
    expect(capture.canContinue, isFalse);
    await capture.analyzePhoto('foto.jpg');
    expect(capture.categories, {WasteCategory.plastico, WasteCategory.vidrio});
    capture
      ..toggle(WasteCategory.vidrio)
      ..toggle(WasteCategory.organico);
    expect(capture.draft.categories, {
      WasteCategory.plastico,
      WasteCategory.organico,
    });
    expect(capture.draft.confidence, closeTo(0.8, 1e-9));
    capture.discard();
    expect(capture.hasPhoto, isFalse);
  });

  test('sin categorías no se puede continuar', () async {
    await capture.analyzePhoto('foto.jpg');
    capture
      ..toggle(WasteCategory.plastico)
      ..toggle(WasteCategory.vidrio);
    expect(capture.canContinue, isFalse);
  });

  test('confirma el lugar y envía el reporte', () async {
    await capture.start();
    await capture.analyzePhoto('foto.jpg');
    final reports = FakeReportRepository();
    final confirm = ConfirmReportViewModel(
      draft: capture.draft,
      userId: 'ana',
      locations: locations,
      reports: reports,
    );
    expect(confirm.canSend, isFalse);
    await confirm.locate();
    confirm
      ..setLevel(AccumulationLevel.critico)
      ..setDescription('Botellas');
    final result = await confirm.send();
    expect(result!.delivered, isTrue);
    final sent = reports.submitted.single;
    expect(sent.placeName, 'Av. General Rumiñahui');
    expect(sent.level, AccumulationLevel.critico);
    expect(sent.userId, 'ana');
    confirm.dispose();
  });

  group('Punto elegido en el mapa', () {
    const plaza = GeoLocation(latitude: -0.22, longitude: -78.51);
    late ConfirmReportViewModel confirm;

    setUp(() async {
      await capture.analyzePhoto('foto.jpg');
      confirm = ConfirmReportViewModel(
        draft: capture.draft,
        userId: 'ana',
        locations: locations,
        reports: FakeReportRepository(),
      );
    });
    tearDown(() => confirm.dispose());

    test('permite enviar sin GPS', () async {
      locations.failure = const Failure('El GPS no respondió.');
      await confirm.locate();
      expect(confirm.canSend, isFalse);
      await confirm.pickLocation(plaza);
      expect(confirm.place!.location, plaza);
      expect(confirm.isPicked, isTrue);
      expect(confirm.error, isNull);
      expect(confirm.canSend, isTrue);
    });

    test('no lo reemplaza una lectura tardía del GPS', () async {
      final gps = locations.gps = Completer();
      final reading = confirm.locate();
      await confirm.pickLocation(plaza);
      expect(confirm.canSend, isTrue);
      gps.complete(quito);
      await reading;
      expect(confirm.place!.location, plaza);
      expect(confirm.isPicked, isTrue);
    });
  });

  test('una foto repetida no recibe el resultado de la anterior', () async {
    final detector = FakeWasteDetector();
    final model = CaptureViewModel(detector, locations);
    addTearDown(model.dispose);
    final first = detector.photos['a.jpg'] = Completer();
    final second = detector.photos['b.jpg'] = Completer();
    final analyses = [model.analyzePhoto('a.jpg')];
    model.discard();
    analyses.add(model.analyzePhoto('b.jpg'));

    first.complete(detector.result);
    await pumpEventQueue();
    expect(model.isAnalyzing, isTrue);
    expect(model.categories, isEmpty);

    second.complete(DetectionResult.empty);
    await Future.wait(analyses);
    expect(model.isAnalyzing, isFalse);
    expect(model.categories, isEmpty);
  });

  test('una foto ilegible muestra un error', () async {
    final detector = FakeWasteDetector();
    final model = CaptureViewModel(detector, locations);
    addTearDown(model.dispose);
    detector.photos['a.jpg'] = Completer()
      ..completeError(const FileSystemException('No existe'));
    await model.analyzePhoto('a.jpg');
    expect(model.error, isNotNull);
    expect(model.isAnalyzing, isFalse);
  });

  test('una foto cuadrada muestra sus detecciones', () async {
    final detector = FakeWasteDetector();
    detector.result = DetectionResult(
      detections: detector.result.detections,
      aspectRatio: 1,
    );
    final model = CaptureViewModel(detector, locations);
    addTearDown(model.dispose);
    await model.analyzePhoto('a.jpg');
    expect(model.showsDetections, isTrue);
  });

  test('sin permiso de ubicación ofrece abrir los ajustes', () async {
    await capture.analyzePhoto('foto.jpg');
    locations.failure = const PermissionFailure('Permiso', openSettings: true);
    final confirm = ConfirmReportViewModel(
      draft: capture.draft,
      userId: 'ana',
      locations: locations,
      reports: FakeReportRepository(),
    );
    await confirm.locate();
    expect(confirm.canSend, isFalse);
    expect(confirm.needsSettings, isTrue);
    confirm.dispose();
  });
}
