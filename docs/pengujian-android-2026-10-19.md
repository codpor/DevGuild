# Pengujian Android fisik — 19 Oktober 2026

Perangkat: Pixel 7a melalui USB/ADB, Android 17 (API 37), layar 1080 × 2400.
Target: APK native `com.devguild.devguild`, versi `1.0.0+1`, minSdk 24,
targetSdk 36. Pengujian alur dimulai pada APK yang sudah terpasang, lalu APK
hasil perbaikan diperbarui memakai `adb install -r` agar data tetap tersedia.

## Metode

Playwright 1.64.1 mendeteksi perangkat melalui `_android.devices()`.
Selector native eksperimental `device.tap()` mengalami timeout, termasuk pada
kontrol yang terlihat di hierarki Android. Karena itu runner
[`tool/android_qa.cjs`](../tool/android_qa.cjs) menggunakan `device.shell()` untuk
membaca hierarki UIAutomator dan mengirim `input tap`, `input text`, serta tombol
Android. Posisi kontrol diambil dari bounds pada hierarki terbaru. Screenshot
aplikasi diambil melalui `device.screenshot()`.

Ini menguji APK pada ponsel fisik. API Android Playwright dijelaskan pada
[dokumentasi resmi](https://playwright.dev/docs/api/class-androiddevice).
Timeout selector dicatat sebagai kendala alat, bukan bug DevGuild.

Akun uji terpisah: NIS `26101901`, password `QaMobile2026`, nama
`QA Android 19 Oktober`.
Review dan balasan menggunakan akun guru demo. Gambar fixture
`devguild-qa-pixel.png` adalah PNG biru 160 × 160 piksel, 539 byte, yang disalin
ke Download perangkat. Data aplikasi tidak dihapus atau direset.

## Hasil alur pada perangkat

| Skenario | Hasil yang diamati |
| --- | --- |
| Registrasi kosong | Error field wajib ditampilkan; akun tidak dibuat |
| Registrasi valid | Akun QA berhasil dibuat dan masuk beranda |
| Password login salah | Pesan `Password salah`; tetap di layar login |
| Pergantian akun siswa/guru | Logout dan login melalui UI berhasil |
| Pembatalan pemilih gambar | Kembali ke form foto, tanpa gambar baru |
| Unggah karya dengan URL salah | Ditolak; error tampil di dalam formulir |
| Perbaikan URL dan pengiriman karya | Karya QA masuk antrean guru |
| Penolakan karya | Catatan guru terbaca pada akun siswa |
| Revisi karya bergambar | Judul/deskripsi bisa diperbaiki; fixture PNG bisa dipilih melalui pemilih native |
| Persetujuan revisi | Revisi masuk antrean guru lalu keluar setelah disetujui |
| Judul tiket hanya spasi | Ditolak dengan error, formulir tetap terbuka |
| Tiket dan balasan guru | Tiket dibuat; balasan tersimpan dan terbaca oleh siswa |
| Pemilihan jawaban terbaik | Status menjadi Solved, jawaban ditandai terbaik, input balasan hilang |
| Poin dan badge | Siswa QA mendapat 55 poin (5 tiket + 50 karya) dan badge Kreator |
| Foto profil | Fixture PNG dipilih dan disimpan melalui UI |

Karya uji: `QA Pixel 19 Oktober Revisi`.
Tiket uji: `QA Tiket Pixel 19 Oktober`.
Data uji dipertahankan agar bisa ditinjau pada perangkat.

## Temuan dan perbaikan

Ditemukan satu kelompok masalah aksesibilitas: lima tombol ikon tidak memiliki
label pada hierarki Android. Tombol tersebut adalah tampil/sembunyikan password
login, password dan konfirmasi password registrasi, serta penutup form karya dan
tiket. Ditambahkan tooltip yang menjelaskan aksi; label password mengikuti
keadaan tampil/tersembunyi.

Tidak ditemukan kegagalan fungsi pada alur di tabel di atas. Hasil ini terbatas
pada skenario dan perangkat yang dijalankan.

## Verifikasi build perbaikan

- `flutter analyze --no-pub`: bersih.
- `flutter test --no-pub --reporter compact`: 151 test lulus.
- `flutter build apk --debug --no-pub`: berhasil.
- `adb install -r build/app/outputs/flutter-apk/app-debug.apk`: berhasil.
- `node --check tool/android_qa.cjs` dan `git diff --check`: lulus.

SHA-256 APK perbaikan:
`7CCF1D8FD31F597FBCA8F1C56E2048A8866F0CC446DDF039122DF90B2495EB83`.

Pemeriksaan pada APK perbaikan, setelah pembaruan dan force-stop:

| Skenario | Hasil |
| --- | --- |
| Cold start | Meminta login kembali; akun QA tetap bisa digunakan |
| Lima label tombol ikon | Terdeteksi pada hierarki Android; label toggle login dan konfirmasi berubah sesuai keadaan |
| Penutup form karya/tiket | Dapat ditekan melalui label baru dan menutup form |
| Foto profil | Nama fixture tetap tersedia saat layar foto dibuka kembali |
| Poin dan badge | Tetap 55 poin dan Kreator |
| Tiket | Status Solved, isi balasan, dan jawaban terbaik tetap tersedia |
| Karya | Judul/deskripsi revisi dan status Tervalidasi tetap tersedia; tombol revisi hilang |
| Gambar karya | Fixture biru tetap tampil pada detail karya, diperiksa melalui screenshot |
| Background lalu kembali | Kembali ke detail karya dengan status Tervalidasi; tidak meminta login ulang |

Sesi login tidak disimpan setelah proses dihentikan; ini sesuai perilaku
penyimpanan lokal aplikasi. Data akun dan konten tetap tersimpan.

Bukti lokal: [log verifikasi akhir](../.dart_tool/android-qa/artifacts/final-verification.log),
[screenshot detail karya](../.dart_tool/android-qa/artifacts/final-verification.png),
[tiket Solved](../.dart_tool/android-qa/artifacts/reply-solve.png), dan
[log kembali dari background](../.dart_tool/android-qa/artifacts/background-resume.log).

## Mengulang pemeriksaan

Persiapan pada PowerShell dari root proyek:

```powershell
npm.cmd install --prefix .dart_tool/android-qa playwright@1.64.1 --no-audit --no-fund
adb devices -l
node tool/android_qa.cjs
```

Runner tanpa argumen hanya membuka DevGuild dan mencatat layar. Untuk menjalankan
skenario, berikan path JSON berisi array langkah, misalnya:

```json
[
  {"action":"tap","selector":{"descRe":"^Profil\\n"}},
  {"action":"assert","name":"akun-qa-terlihat","selector":{"descRe":"QA Android 19 Oktober"}}
]
```

```powershell
node tool/android_qa.cjs .dart_tool/android-qa/contoh.json
```

Skenario harus disesuaikan dengan layar dan data saat itu. Registrasi dan aksi
lain mengubah data; runner tidak melakukan reset. Selector harus unik, kecuali
langkah memberikan `index` berdasarkan hierarki yang sudah diperiksa. `fill`
mendukung ASCII tanpa `%`; nilai non-password diverifikasi sesudah pengisian.
Jika ada beberapa perangkat, pilih melalui `$env:ANDROID_SERIAL`.

Untuk meneruskan pemilih berkas yang sedang terbuka, gunakan
`$env:ANDROID_QA_RESUME = '1'`, lalu hapus variabel itu sebelum menjalankan
skenario aplikasi baru. Biarkan ponsel tidak disentuh selama runner berjalan.
Runner berhenti jika hierarki DevGuild atau pemilih berkas tidak terdeteksi.

Artefak dan skenario sesi ini tersimpan lokal di `.dart_tool/android-qa/`
(diabaikan Git). XML dan screenshot disimpan untuk layar aplikasi. Pada pemilih
berkas, runner hanya menyimpan ringkasan kontrol navigasi dan nama fixture QA.

## Batas cakupan dan pengujian berikutnya

- Batas gambar 5 MB, gambar rusak, JPEG, dan foto beresolusi besar belum diuji
  dengan pemilih berkas pada perangkat ini.
- Rotasi, ukuran font sistem besar, TalkBack, izin dicabut, kondisi memori
  rendah, dan mode tanpa jaringan belum diuji secara khusus.
- Force-stop memeriksa pembukaan ulang proses; ini tidak mencakup semua jenis
  penghentian proses oleh Android.
- Belum mencakup OEM/versi Android lain, performa jangka panjang, atau APK release.
- Data lokal dibagikan oleh akun pada instalasi yang sama; sinkronisasi lintas
  perangkat tetap di luar cakupan aplikasi saat ini.
