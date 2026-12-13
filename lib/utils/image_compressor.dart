import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Shrinks a picked photo so it can be stored *inside* a Firestore document
/// as a base64 string (no Firebase Storage needed, so it works on the free
/// Spark plan).
///
/// A Firestore document can be at most 1 MB. Base64 makes data about 4/3
/// bigger, so the JPEG is kept at or under [maxJpegBytes] (200 KB, about
/// 270 KB as text). That leaves plenty of room for the other fields.
class ImageCompressor {
  ImageCompressor._();

  /// Longest side of the stored photo, in pixels. Enough for a phone screen.
  static const int maxSide = 720;

  /// Upper limit for the JPEG bytes before base64.
  static const int maxJpegBytes = 200 * 1024;

  /// Upper limit for the base64 text. firestore.rules checks the same number.
  static const int maxBase64Length = 300000;

  /// Runs [compressSync] on a background isolate so the UI does not freeze.
  static Future<String> toBase64Jpeg(Uint8List original) =>
      compute(_compressToBase64, original);

  static String _compressToBase64(Uint8List original) =>
      base64Encode(compressSync(original));

  /// Decodes any common format (JPEG, PNG, HEIC is converted by the picker),
  /// fixes the camera rotation, scales the longest side down to [maxSide]
  /// and re-encodes as JPEG, lowering quality (and then size) until it fits
  /// in [maxJpegBytes]. Throws [FormatException] for files that are not
  /// pictures.
  static Uint8List compressSync(Uint8List original) {
    final decoded = img.decodeImage(original);
    if (decoded == null) {
      throw const FormatException('That file is not a picture.');
    }
    var image = img.bakeOrientation(decoded);
    var side = maxSide;
    while (true) {
      image = _fit(image, side);
      for (final quality in const [75, 60, 45, 35]) {
        final jpg = img.encodeJpg(image, quality: quality);
        if (jpg.length <= maxJpegBytes) return Uint8List.fromList(jpg);
      }
      if (side <= 240) {
        throw const FormatException('The picture could not be made small.');
      }
      side = (side * 0.75).round();
    }
  }

  static img.Image _fit(img.Image image, int side) {
    final longest = image.width > image.height ? image.width : image.height;
    if (longest <= side) return image;
    return image.width >= image.height
        ? img.copyResize(
            image,
            width: side,
            interpolation: img.Interpolation.average,
          )
        : img.copyResize(
            image,
            height: side,
            interpolation: img.Interpolation.average,
          );
  }
}
