import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_selector/file_selector.dart';

import '../models/local_image.dart';

class ImageSelectionException implements Exception {
  final String message;
  const ImageSelectionException(this.message);
  @override
  String toString() => message;
}

class ImagePickerService {
  static const maxBytes = 5 * 1024 * 1024;
  static const maxStoredBytes = 900000;
  static const maxPixels = 24 * 1024 * 1024;

  static Future<LocalImage?> pickImage() async {
    const type = XTypeGroup(
      label: 'Gambar PNG atau JPEG',
      extensions: ['png', 'jpg', 'jpeg'],
      uniformTypeIdentifiers: ['public.png', 'public.jpeg'],
      mimeTypes: ['image/png', 'image/jpeg'],
    );
    final file = await openFile(acceptedTypeGroups: [type]);
    if (file == null) return null;
    if (await file.length() > maxBytes) {
      throw const ImageSelectionException('Ukuran gambar maksimal 5 MB.');
    }
    return fromBytes(await file.readAsBytes(), file.name);
  }

  static Future<LocalImage> fromBytes(Uint8List bytes, String name) async {
    if (bytes.isEmpty || bytes.length > maxBytes) {
      throw const ImageSelectionException(
        'Pilih gambar berukuran maksimal 5 MB.',
      );
    }
    final png =
        bytes.length >= 8 &&
        bytes[0] == 137 &&
        bytes[1] == 80 &&
        bytes[2] == 78 &&
        bytes[3] == 71 &&
        bytes[4] == 13 &&
        bytes[5] == 10 &&
        bytes[6] == 26 &&
        bytes[7] == 10;
    final jpeg =
        bytes.length >= 3 &&
        bytes[0] == 255 &&
        bytes[1] == 216 &&
        bytes[2] == 255;
    if (!png && !jpeg) {
      throw const ImageSelectionException('Format gambar harus PNG atau JPEG.');
    }
    try {
      // On web, the sizing callback may run after a first decode. Reject
      // oversized PNG/JPEG headers before handing the bytes to the codec.
      final size = _encodedSize(bytes, png: png);
      _validateSize(size.width, size.height);
      Uint8List? normalized;
      for (final maxSide in const [1600, 1200, 900, 640, 480]) {
        final candidate = await _encodePngWithMaxSide(bytes, maxSide);
        if (candidate != null && candidate.length <= maxStoredBytes) {
          normalized = candidate;
          break;
        }
      }
      if (normalized == null) {
        throw const ImageSelectionException(
          'Gambar terlalu besar setelah diproses (maksimal 900 KB). Pilih gambar yang lebih kecil.',
        );
      }
      return LocalImage(name: name, bytes: normalized);
    } on ImageSelectionException {
      rethrow;
    } catch (_) {
      throw const ImageSelectionException(
        'Gambar rusak atau tidak dapat dibaca.',
      );
    }
  }

  static Future<Uint8List?> _encodePngWithMaxSide(
    Uint8List bytes,
    int maxSide,
  ) async {
    ui.Codec? codec;
    ui.Image? image;
    try {
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      // This API owns/disposes buffer and supports intrinsic sizes on web;
      // ImageDescriptor.encoded(...).width/height does not on that platform.
      codec = await ui.instantiateImageCodecWithSize(
        buffer,
        getTargetSize: (width, height) {
          _validateSize(width, height);
          final longest = width > height ? width : height;
          final scale = longest > maxSide ? maxSide / longest : 1.0;
          return ui.TargetImageSize(
            width: (width * scale).round().clamp(1, maxSide),
            height: (height * scale).round().clamp(1, maxSide),
          );
        },
      );
      image = (await codec.getNextFrame()).image;
      final encoded = await image.toByteData(format: ui.ImageByteFormat.png);
      if (encoded == null) return null;
      return encoded.buffer.asUint8List(
        encoded.offsetInBytes,
        encoded.lengthInBytes,
      );
    } finally {
      image?.dispose();
      codec?.dispose();
    }
  }

  static void _validateSize(int width, int height) {
    if (width <= 0 || height <= 0) {
      throw const ImageSelectionException(
        'Gambar rusak atau tidak dapat dibaca.',
      );
    }
    if (width * height > maxPixels) {
      throw const ImageSelectionException(
        'Resolusi gambar terlalu besar (maksimal 24 megapiksel).',
      );
    }
  }

  // Read only dimensions; the platform codec still validates the image data.
  static ({int width, int height}) _encodedSize(
    Uint8List bytes, {
    required bool png,
  }) {
    const corrupt = ImageSelectionException(
      'Gambar rusak atau tidak dapat dibaca.',
    );
    if (png) {
      if (bytes.length < 33 ||
          ByteData.sublistView(bytes).getUint32(8) != 13 ||
          bytes[12] != 73 ||
          bytes[13] != 72 ||
          bytes[14] != 68 ||
          bytes[15] != 82) {
        throw corrupt;
      }
      final data = ByteData.sublistView(bytes);
      return (width: data.getUint32(16), height: data.getUint32(20));
    }

    var offset = 2; // Skip JPEG SOI.
    while (offset < bytes.length) {
      if (bytes[offset++] != 255) throw corrupt;
      while (offset < bytes.length && bytes[offset] == 255) {
        offset++;
      }
      if (offset >= bytes.length) throw corrupt;
      final marker = bytes[offset++];
      if (marker == 0 || marker == 0xD9 || marker == 0xDA) throw corrupt;
      if (marker == 0x01 || (marker >= 0xD0 && marker <= 0xD8)) continue;
      if (offset + 2 > bytes.length) throw corrupt;
      final length = (bytes[offset] << 8) | bytes[offset + 1];
      if (length < 2 || offset + length > bytes.length) throw corrupt;
      final isFrame =
          marker >= 0xC0 &&
          marker <= 0xCF &&
          marker != 0xC4 &&
          marker != 0xC8 &&
          marker != 0xCC;
      if (isFrame) {
        if (length < 8) throw corrupt;
        return (
          width: (bytes[offset + 5] << 8) | bytes[offset + 6],
          height: (bytes[offset + 3] << 8) | bytes[offset + 4],
        );
      }
      offset += length;
    }
    throw corrupt;
  }
}
