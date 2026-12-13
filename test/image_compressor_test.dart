import 'dart:convert';
import 'dart:typed_data';

import 'package:campus_assistant/utils/image_compressor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  test('a large noisy photo is shrunk to fit inside a Firestore document', () {
    // 2400x1800 with random-ish noise: the worst case for JPEG size.
    final big = img.Image(width: 2400, height: 1800);
    var seed = 7;
    for (final p in big) {
      seed = (seed * 1103515245 + 12345) & 0x7fffffff;
      p
        ..r = seed & 0xff
        ..g = (seed >> 8) & 0xff
        ..b = (seed >> 16) & 0xff;
    }
    final original = Uint8List.fromList(img.encodePng(big));
    final jpg = ImageCompressor.compressSync(original);
    expect(jpg.length, lessThanOrEqualTo(ImageCompressor.maxJpegBytes));
    expect(
      base64Encode(jpg).length,
      lessThanOrEqualTo(ImageCompressor.maxBase64Length),
    );
    final out = img.decodeJpg(jpg)!;
    expect(out.width, lessThanOrEqualTo(ImageCompressor.maxSide));
    expect(out.height, lessThanOrEqualTo(ImageCompressor.maxSide));
    // Shape is kept (4:3).
    expect(out.width / out.height, closeTo(4 / 3, 0.02));
  });

  test('a small picture is kept at its size', () {
    final small = img.Image(width: 300, height: 400);
    img.fill(small, color: img.ColorRgb8(200, 120, 40));
    final jpg = ImageCompressor.compressSync(
      Uint8List.fromList(img.encodePng(small)),
    );
    final out = img.decodeJpg(jpg)!;
    expect([out.width, out.height], [300, 400]);
  });

  test('a file that is not a picture is rejected', () {
    expect(
      () => ImageCompressor.compressSync(
        Uint8List.fromList(utf8.encode('hello')),
      ),
      throwsFormatException,
    );
  });
}
