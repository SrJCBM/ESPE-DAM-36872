import 'dart:typed_data';

import '../entities/detection.dart';

/// Cuadro de cámara en formato YUV 4:2:0.
class CameraFrame {
  const CameraFrame({
    required this.width,
    required this.height,
    required this.y,
    required this.u,
    required this.v,
    required this.yRowStride,
    required this.uvRowStride,
    required this.uvPixelStride,
    required this.rotationDegrees,
  });

  final int width;
  final int height;
  final Uint8List y;
  final Uint8List u;
  final Uint8List v;
  final int yRowStride;
  final int uvRowStride;
  final int uvPixelStride;

  /// Giro horario que endereza la imagen: 0, 90, 180 o 270.
  final int rotationDegrees;
}

abstract interface class WasteDetector {
  Future<void> warmUp();

  Future<DetectionResult> detectPhoto(String path);

  /// Devuelve `null` si el detector todavía procesa el cuadro anterior.
  Future<DetectionResult?> detectFrame(CameraFrame frame);

  Future<void> dispose();
}
