import 'dart:ui' as ui;

import 'package:devguild/models/models.dart';
import 'package:devguild/providers/auth_provider.dart';
import 'package:devguild/repositories/mock_repository.dart';
import 'package:devguild/services/image_picker_service.dart';
import 'package:devguild/utils/result.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

class _RemoteSyncMockRepository extends MockRepository {
  final Set<VoidCallback> _listeners = {};

  @override
  void addRemoteListener(VoidCallback listener) => _listeners.add(listener);

  @override
  void removeRemoteListener(VoidCallback listener) => _listeners.remove(listener);

  void simulateRemoteUserUpdate(UserModel updated) {
    final index = state.users.indexWhere((u) => u.id == updated.id);
    if (index >= 0) {
      state.users[index] = updated;
    } else {
      state.users.add(updated);
    }
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AuthProvider remote user sync', () {
    test('currentUser reflects updated UserModel instance from repository', () {
      final repo = _RemoteSyncMockRepository();
      final auth = AuthProvider(repo);
      addTearDown(auth.dispose);

      final loginResult = auth.login('2201', 'password123');
      expect(loginResult, isA<Success<UserModel>>());
      final initialUser = auth.currentUser!;
      expect(initialUser.activeRole, UserRole.mentor);
      expect(auth.canModerateTicket(), isFalse);

      var notified = 0;
      auth.addListener(() => notified++);

      // Simulate Firestore snapshot replacing the UserModel instance.
      final updated = UserModel(
        id: initialUser.id,
        nis: initialUser.nis,
        password: initialUser.password,
        name: initialUser.name,
        kelas: initialUser.kelas,
        role: initialUser.role,
        isActive: true,
        activeRole: UserRole.moderator,
        poin: initialUser.poin + 50,
      );
      repo.simulateRemoteUserUpdate(updated);

      expect(notified, greaterThan(0));
      expect(auth.currentUser, same(updated));
      expect(auth.currentUser!.activeRole, UserRole.moderator);
      expect(auth.currentUser!.poin, initialUser.poin + 50);
      expect(auth.canModerateTicket(), isTrue);
    });

    test('currentUser becomes null when deactivated remotely', () {
      final repo = _RemoteSyncMockRepository();
      final auth = AuthProvider(repo);
      addTearDown(auth.dispose);

      expect(auth.login('2201', 'password123'), isA<Success<UserModel>>());
      final initialUser = auth.currentUser!;

      repo.simulateRemoteUserUpdate(
        UserModel(
          id: initialUser.id,
          nis: initialUser.nis,
          password: initialUser.password,
          name: initialUser.name,
          kelas: initialUser.kelas,
          role: initialUser.role,
          isActive: false,
        ),
      );

      expect(auth.currentUser, isNull);
      expect(auth.canReplyToTicket(), isFalse);
      expect(auth.canModerateTicket(), isFalse);
    });
  });

  group('ImagePickerService Firestore size cap', () {
    test('encoded image output stays within maxStoredBytes (900 KB)', () async {
      // Create a 1600x1600 noisy image that would be large as uncompressed/full PNG.
      const width = 1600;
      const height = 1600;
      final pixels = Uint8List(width * height * 4);
      for (var i = 0; i < pixels.length; i += 4) {
        final v = (i * 2654435761) & 0xFF;
        pixels[i] = v;
        pixels[i + 1] = (v * 3) & 0xFF;
        pixels[i + 2] = (v * 7) & 0xFF;
        pixels[i + 3] = 255;
      }

      final descriptor = ui.ImageDescriptor.raw(
        await ui.ImmutableBuffer.fromUint8List(pixels),
        width: width,
        height: height,
        pixelFormat: ui.PixelFormat.rgba8888,
      );
      final codec = await descriptor.instantiateCodec();
      final frame = await codec.getNextFrame();
      final pngData = await frame.image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      frame.image.dispose();
      codec.dispose();
      descriptor.dispose();

      final rawBytes = pngData!.buffer.asUint8List(
        pngData.offsetInBytes,
        pngData.lengthInBytes,
      );

      // If the generated PNG fits under 5 MB, ImagePickerService should either
      // downscale it to <= maxStoredBytes or throw ImageSelectionException.
      if (rawBytes.length <= ImagePickerService.maxBytes) {
        try {
          final result = await ImagePickerService.fromBytes(
            rawBytes,
            'noisy.png',
          );
          expect(
            result.bytes.length,
            lessThanOrEqualTo(ImagePickerService.maxStoredBytes),
          );
        } on ImageSelectionException catch (e) {
          expect(e.message, contains('900 KB'));
        }
      }
    });
  });
}
