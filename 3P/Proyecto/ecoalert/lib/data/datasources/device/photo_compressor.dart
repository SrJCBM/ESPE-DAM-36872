import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Reduce la foto para guardarla en un documento de Firestore.
class PhotoCompressor {
  const PhotoCompressor({this.maxSide = 1024, this.maxBytes = 400 * 1024});

  final int maxSide;
  final int maxBytes;

  Future<Uint8List> compress(String path) async {
    final bytes = await File(path).readAsBytes();
    final side = maxSide, limit = maxBytes;
    return Isolate.run(() => compressBytes(bytes, side, limit));
  }

  /// Endereza y escala la imagen, y retira los metadatos EXIF del original.
  static Uint8List compressBytes(Uint8List bytes, int maxSide, int maxBytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) throw const FormatException('Imagen no compatible');
    var photo = img.bakeOrientation(decoded);
    if (photo.width > maxSide || photo.height > maxSide) {
      photo = photo.width >= photo.height
          ? img.copyResize(photo, width: maxSide)
          : img.copyResize(photo, height: maxSide);
    }
    photo.exif = img.ExifData();
    for (var quality = 80; ; quality -= 15) {
      final jpeg = img.encodeJpg(photo, quality: quality);
      if (jpeg.length <= maxBytes || quality <= 20) return jpeg;
    }
  }
}
