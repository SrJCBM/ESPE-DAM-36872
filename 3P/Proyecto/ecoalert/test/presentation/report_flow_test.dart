import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:ecoalert/domain/entities/accumulation_level.dart';
import 'package:ecoalert/domain/entities/detection.dart';
import 'package:ecoalert/domain/entities/failure.dart';
import 'package:ecoalert/domain/entities/geo_location.dart';
import 'package:ecoalert/domain/entities/waste_category.dart';
import 'package:ecoalert/domain/repositories/waste_detector.dart';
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

  group('vista en vivo', () {
    final frame = CameraFrame(
      width: 2,
      height: 2,
      y: Uint8List(4),
      u: Uint8List(1),
      v: Uint8List(1),
      yRowStride: 2,
      uvRowStride: 1,
      uvPixelStride: 1,
      rotationDegrees: 0,
    );
    DetectionResult seen(List<(WasteCategory, double)> items) =>
        DetectionResult(
          detections: [
            for (final (category, size) in items)
              Detection(
                category: category,
                confidence: 0.8,
                box: BoundingBox(0.1, 0.1, 0.1 + size, 0.1 + size),
              ),
          ],
          aspectRatio: 1,
        );
    late FakeWasteDetector detector;
    late CaptureViewModel model;
    setUp(() {
      detector = FakeWasteDetector();
      model = CaptureViewModel(detector, locations);
      addTearDown(model.dispose);
    });
    Future<void> show(List<(WasteCategory, double)> items) {
      detector.result = seen(items);
      return model.analyzeFrame(frame);
    }

    test('solo muestra lo que aparece en dos cuadros seguidos', () async {
      await show([(WasteCategory.papel, 0.5)]);
      expect(model.result.detections, isEmpty);
      await show([(WasteCategory.papel, 0.5), (WasteCategory.vidrio, 0.2)]);
      expect(model.result.categories, {WasteCategory.papel});
      await show([]);
      await show([(WasteCategory.papel, 0.5)]);
      expect(model.result.detections, isEmpty);
    });

    test('pide acercarse si el residuo se ve pequeño o no se ve', () async {
      expect(model.shouldMoveCloser, isFalse);
      await show([]);
      expect(model.shouldMoveCloser, isFalse);
      await show([]);
      expect(model.shouldMoveCloser, isTrue);
      await show([(WasteCategory.papel, 0.5)]);
      await show([(WasteCategory.papel, 0.5)]);
      expect(model.shouldMoveCloser, isFalse);
      await show([(WasteCategory.papel, 0.1)]);
      await show([(WasteCategory.papel, 0.1)]);
      expect(model.shouldMoveCloser, isTrue);
    });

    test('la foto también avisa si el residuo quedó lejos', () async {
      detector.result = seen([(WasteCategory.papel, 0.1)]);
      await model.analyzePhoto('lejos.jpg');
      expect(model.shouldMoveCloser, isTrue);
      detector.result = seen([(WasteCategory.papel, 0.6)]);
      await model.analyzePhoto('cerca.jpg');
      expect(model.shouldMoveCloser, isFalse);
    });
  });

  test('un montón de residuos pequeños cuenta como una sola zona', () {
    const result = DetectionResult(
      detections: [
        Detection(
          category: WasteCategory.plastico,
          confidence: 0.8,
          box: BoundingBox(0.1, 0.2, 0.2, 0.3),
        ),
        Detection(
          category: WasteCategory.papel,
          confidence: 0.8,
          box: BoundingBox(0.5, 0.6, 0.6, 0.7),
        ),
      ],
      aspectRatio: 1,
    );
    expect(result.coverage, closeTo(0.25, 1e-9));
    expect(DetectionResult.empty.coverage, 0);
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
