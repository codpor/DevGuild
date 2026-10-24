# Image fixtures

These solid-color images are deterministic test inputs generated with Pillow.
They contain no user photos. They are not production Flutter assets.

- `valid.jpg`: baseline JPEG, 640 × 360.
- `progressive.jpg`: progressive JPEG, 360 × 640.
- `rotated.jpg`: 640 × 360 JPEG with EXIF orientation 6; decoded display size
  is 360 × 640.
- `landscape.png`: 4096 × 2048, expected normalized size 1600 × 800.
- `portrait.png`: 2000 × 4000, expected normalized size 800 × 1600.
- `too-many-pixels.png`: 6000 × 4500, above the service's existing limit.

Native Android UI checks use copies of these files. The over-5-MB UI fixture
is a valid small PNG padded to 5 × 1024 × 1024 + 1 bytes; the corrupt UI fixture
contains only the first 40 bytes of that small PNG.

The automated Dart tests generate PNG inputs with `PictureRecorder`. JPEG bytes
are embedded in `../jpeg_fixtures.dart` so the same tests do not depend on
`dart:io` or production asset declarations when compiled for web.
