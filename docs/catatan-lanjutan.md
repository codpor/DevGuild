# Catatan untuk melanjutkan DevGuild

Disimpan: 19 Oktober 2026. Pekerjaan dihentikan sementara atas permintaan
pengguna untuk mengerjakan hal lain. Dokumen ini merangkum percakapan dan posisi
terakhir proyek, bukan ekspor percakapan verbatim. Jangan melanjutkan pengujian
atau mengendalikan perangkat sebelum pengguna meminta melanjutkan.

## Progres terakhir

- Aplikasi Flutter memiliki alur siswa/guru, karya dan revisi, Klinik Kode,
  poin, badge, dan foto profil. Penyimpanan memakai Sembast lokal; belum ada
  sinkronisasi data lintas perangkat.
- Pengujian APK native dilakukan pada Pixel 7a, Android 17/API 37, menggunakan
  Playwright Android melalui shell dan hierarki UIAutomator. Selector native
  langsung Playwright mengalami timeout; runner alternatif ada di
  `tool/android_qa.cjs`.
- Registrasi/login, validasi URL karya, penolakan/revisi/persetujuan karya,
  pembuatan/balasan/penyelesaian tiket, pemilih gambar, foto profil, poin, dan
  badge berhasil diperiksa.
- Foto, karya, tiket, poin, dan badge tetap tersedia setelah pembaruan APK dan
  force-stop. Sesi login memang tidak disimpan setelah proses dihentikan.
- Label aksesibilitas lima tombol diperbaiki pada layar login, registrasi,
  form karya, dan form tiket. APK debug perbaikan sudah dipasang dengan
  `adb install -r`, tanpa menghapus data aplikasi.
- Verifikasi terakhir: 151 test Flutter lulus, analyzer bersih, build APK debug
  berhasil, pemeriksaan sintaks runner dan `git diff --check` lulus.

Rincian dan batas pengujian ada di
[laporan Android fisik](pengujian-android-2026-10-19.md). Pengujian web dan widget
sebelumnya ada di [laporan alur](pengujian-alur.md).

## Rencana yang disepakati

Pengguna menyatakan akan menyelesaikan langkah berikut nanti. Urutannya:

1. **Prioritas saat melanjutkan:** tuntaskan kasus batas gambar pada Android:
   ukuran lebih dari 5 MB, file rusak, JPEG, resolusi besar, serta mengganti dan
   menghapus gambar. Periksa pesan error dan keadaan gambar sebelumnya.
2. Uji rotasi, ukuran font sistem besar, dan TalkBack.
3. Buat APK release dan ulangi alur utama pada perangkat.
4. Setelah Android stabil, kerjakan backend dan sinkronisasi agar siswa dan
   guru dapat memakai perangkat berbeda.

## Keadaan kerja yang perlu dipertahankan

- Perubahan sesi ini **belum di-commit**. Saat catatan dibuat, perubahan ada di
  `README.md`, `lib/screens/login_screen.dart`,
  `lib/screens/register_screen.dart`, `lib/screens/siswa/clinic_tab.dart`, dan
  `lib/screens/siswa/showcase_tab.dart`. Laporan Android dan folder `tool/` juga
  masih belum dilacak Git. Catatan ini merupakan file tambahan sesi tersebut.
- Jangan menghapus/reset data perangkat untuk memudahkan pengujian.
- Akun QA, karya `QA Pixel 19 Oktober Revisi`, dan tiket
  `QA Tiket Pixel 19 Oktober` dipertahankan untuk peninjauan. Informasi login QA
  tersedia di laporan Android.
- Fixture `devguild-qa-pixel.png` berada di Download perangkat. Artefak dan
  skenario pengujian berada di `.dart_tool/android-qa/`, yang diabaikan Git.
- Dua APK helper driver Playwright yang dipasang selama pengujian sudah dihapus;
  runner shell tidak memerlukannya.
- Sebelum pengujian berikut, periksa kembali perangkat yang terhubung dan posisi
  layar. Koordinasikan agar ponsel tidak disentuh selama aksi otomatis berjalan.

Untuk melanjutkan, pengguna dapat mengatakan: **“Lanjutkan DevGuild dari
docs/catatan-lanjutan.md, mulai pengujian batas gambar Android.”**
