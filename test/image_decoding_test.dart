import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:devguild/services/image_picker_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/jpeg_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<Uint8List> fixture(String name) async {
    if (jpegFixtures.containsKey(name)) {
      return base64Decode(jpegFixtures[name]!);
    }
    final (width, height) = switch (name) {
      'landscape.png' => (4096, 2048),
      'portrait.png' => (2000, 4000),
      'too-many-pixels.png' => (6000, 4500),
      _ => throw ArgumentError.value(name),
    };
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawColor(const ui.Color(0xFF506EDC), ui.BlendMode.src);
    final picture = recorder.endRecording();
    final image = await picture.toImage(width, height);
    final data = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    image.dispose();
    picture.dispose();
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  Future<void> expectSize(String name, int width, int height) async {
    final result = await ImagePickerService.fromBytes(
      await fixture(name),
      name,
    );
    expect(result.name, name);
    expect(result.bytes.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
    final codec = await ui.instantiateImageCodec(result.bytes);
    try {
      final frame = await codec.getNextFrame();
      try {
        expect(frame.image.width, width);
        expect(frame.image.height, height);
      } finally {
        frame.image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }

  test('landscape PNG scales down while preserving its aspect ratio', () async {
    await expectSize('landscape.png', 1600, 800);
  });

  test('portrait PNG scales down while preserving its aspect ratio', () async {
    await expectSize('portrait.png', 800, 1600);
  });

  test('JPEG normalizes to PNG without upscaling', () async {
    await expectSize('valid.jpg', 640, 360);
  });

  test('progressive JPEG is supported', () async {
    await expectSize('progressive.jpg', 360, 640);
  });

  test('JPEG EXIF orientation is preserved when normalizing', () async {
    await expectSize('rotated.jpg', 360, 640);
  });

  test('oversized JPEG metadata is rejected before decoding', () async {
    // APP segment followed by a 6000 x 4500 SOF; no pixel stream is needed
    // to reject the dimensions before invoking a platform decoder.
    final bytes = Uint8List.fromList([
      0xFF,
      0xD8,
      0xFF,
      0xE0,
      0,
      4,
      0,
      0,
      0xFF,
      0xC0,
      0,
      8,
      8,
      0x11,
      0x94,
      0x17,
      0x70,
      1,
    ]);
    await expectLater(
      ImagePickerService.fromBytes(bytes, 'oversized.jpg'),
      throwsA(
        isA<ImageSelectionException>().having(
          (e) => e.message,
          'message',
          contains('Resolusi gambar terlalu besar'),
        ),
      ),
    );
  });

  test(
    'large encoded dimensions are rejected with the resolution error',
    () async {
      await expectLater(
        ImagePickerService.fromBytes(
          await fixture('too-many-pixels.png'),
          'too-many-pixels.png',
        ),
        throwsA(
          isA<ImageSelectionException>().having(
            (e) => e.message,
            'message',
            contains('Resolusi gambar terlalu besar'),
          ),
        ),
      );
    },
  );

  test('malformed JPEG segment lengths do not reach the decoder', () async {
    for (final bytes in [
      [255, 216, 255],
      [255, 216, 255, 224, 0, 1],
      [255, 216, 255, 224, 255, 255],
      [255, 216, 255, 192, 0, 8, 8, 0, 1],
    ]) {
      await expectLater(
        ImagePickerService.fromBytes(Uint8List.fromList(bytes), 'broken.jpg'),
        throwsA(isA<ImageSelectionException>()),
      );
    }
  });
}
