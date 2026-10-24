# DevGuild

Aplikasi Flutter untuk showcase karya, klinik kode, dan pengelolaan siswa PPLG.

## Menjalankan

```sh
flutter pub get
flutter run
```

Untuk web, gunakan origin dan port yang sama agar database browser yang sama dibuka:

```sh
flutter run -d chrome --web-port 7357
```

Akun demo siswa: NIS `2201`, password `password123`.
Akun demo guru: NIS `9999`, password `admin123`.

## Emulator Android di laptop

Profil Pixel 7a Android 16 dapat dibuka sekaligus menjalankan aplikasi melalui
PowerShell:

```powershell
.\tool\run_android.ps1
```

Jika emulator sudah berjalan, gunakan `flutter run -d emulator-5554`.
Lihat [panduan emulator Android](docs/emulator-android.md) untuk pilihan perintah
dan pengaturan tampilan.

## Identitas dan splash Android

Nama aplikasi yang terpasang adalah **DevGuild**. Login, pendaftaran, dan splash
Flutter memakai widget `DevGuildLogo` yang sama. Android memakai logo terminal
tersebut pada ikon launcher legacy/adaptive/monochrome dan splash native, termasuk
Android 12 ke atas. Splash Flutter menunggu penyimpanan benar-benar siap; kegagalan
membuka data menyediakan tombol coba lagi.

Sumber ikon dan lisensi berada di [assets/branding](assets/branding/README.md).
Ikon dapat diregenerasi dengan `python tool/generate_branding.py --flutter C:/flutter`
setelah memasang Pillow dan fonttools. Tidak ada dependency runtime baru.

Untuk APK pengujian, jalankan `flutter build apk --release`. Konfigurasi saat ini
masih menandatangani release dengan kunci debug; atur kunci distribusi sendiri
sebelum menerbitkan aplikasi.

Hasil pemeriksaan emulator dan batas cakupannya tersedia pada
[pengujian tahap 3](docs/pengujian-tahap3-2026-10-24.md).

## Penyimpanan lokal

Aplikasi menggunakan Sembast. Pada Android, iOS, dan desktop, database `devguild.db`
berada di direktori application support milik aplikasi. Pada web, database `devguild`
disimpan di IndexedDB browser. Data demo hanya diisi jika database belum memiliki state.

Data tersimpan meliputi akun dan hash password, status aktif, foto profil,
karya dan screenshot, revisi serta catatan guru, tiket beserta balasan,
permohonan role, poin, badge, like, dan riwayat aktivitas.
Gambar disimpan sebagai byte database sehingga tidak bergantung pada lokasi file asli.
Pengguna masuk kembali setelah aplikasi dibuka; sesi login tidak disimpan.

Perubahan provider memicu autosave. Notifikasi dalam satu aksi digabungkan, lalu
seluruh state ditulis dalam satu transaksi. Indikator penyimpanan tetap tampil sampai
penulisan selesai. Jika penyimpanan gagal, aplikasi menampilkan pesan dan tombol coba
lagi, sementara database terakhir yang berhasil disimpan tetap dipertahankan.
Penutupan normal desktop menunggu penyimpanan; pemaksaan berhenti saat indikator
masih tampil dapat kehilangan perubahan yang belum selesai ditulis.

Format data memiliki `schemaVersion` (saat ini `2`); versi `1` tetap dapat dibaca
dan ditulis sebagai versi `2` pada penyimpanan berikutnya. Lampiran tiket, laporan
balasan dan riwayat pencabutan akses ikut disimpan. Data rusak atau versi yang tidak
didukung menghentikan proses membuka database dan menampilkan opsi coba lagi;
aplikasi tidak menghapus atau mengganti data tersebut dengan data demo.

## Lampiran tiket dan moderasi balasan

Tiket dapat menyertakan satu gambar PNG/JPEG opsional melalui pemilih gambar yang
sama dengan foto/karya, dengan batas 5 MB dan normalisasi gambar. Lampiran disimpan
bersama tiket dan dapat dibuka pada tampilan yang mendukung zoom.

Mentee dapat melaporkan balasan Mentor/Moderator siswa lain, satu laporan per
balasan dari setiap pelapor. Guru meninjau melalui kartu **Laporan Balasan** pada
dashboard atau tombol **Review Laporan** di Klinik/Monitoring. Penolakan laporan
mempertahankan balasan; **Hapus dan Tegur** menghapus balasan serta menyimpan
catatan guru sebagai teguran penulis. Salinan balasan dan keputusan tetap tersimpan.
Pelapor melihat hasil pada **Laporan Saya**, termasuk jika balasan sudah dihapus.
Jika jawaban terbaik dihapus, tiket dibuka kembali; poin yang telah diperoleh
sebelumnya tidak ditarik otomatis. Pelaporan/review tidak memberi poin.

Guru dapat mencabut akses Mentor/Moderator melalui menu siswa atau detail siswa,
dengan alasan wajib. Siswa kembali menjadi Mentee, pending pengajuannya dibatalkan,
dan akses menjawab/moderasi dihentikan. Poin, foto dan karya tetap dipertahankan.
Pengajuan baru dan persetujuan guru diperlukan untuk memperoleh akses kembali.

Hasil **217 tes**, pemeriksaan UI Android lintas peran, dan bukti persistensi
tersedia pada [pengujian tahap 4](docs/pengujian-tahap4-2026-10-25.md).
Pada web, pemeriksaan revisi mencegah tab lama menimpa perubahan dari tab lain.
Saat konflik, buka kembali aplikasi untuk memuat data terbaru. Gunakan satu instance
aplikasi native untuk satu database file.

Database ini berlaku per instalasi/perangkat atau origin browser. Menghapus data
aplikasi/browser menghapus database lokal. Sinkronisasi antarperangkat dan autentikasi
server membutuhkan integrasi backend pada tahap berikutnya.

## Pengajuan peran siswa

Mentee dapat mengajukan Mentor setelah memiliki minimal **50 poin** dan
**1 karya yang disetujui guru**. Riwayat membalas tiket tidak menjadi syarat
awal karena Mentee belum memiliki izin menjawab. Pengajuan tetap membutuhkan
persetujuan guru; akun yang masih pending atau ditolak belum dapat membalas.
Catatan penolakan terlihat pada profil siswa serta riwayat keputusan guru.

Moderator adalah peran siswa dengan syarat terpisah: **150 poin**, **3 karya
tervalidasi**, dan **10 tiket dijawab**, disertai persetujuan guru.
Pemeriksaan alur serta bukti emulator dicatat pada
[pengujian kenaikan peran](docs/pengujian-role-2026-10-24.md).

## Pemeriksaan

```sh
flutter analyze --no-pub
flutter test --no-pub
```

`local_persistence_test.dart` memeriksa alur provider setelah repository dibuka ulang,
kegagalan penyimpanan, konflik revisi, dan penutupan/pembukaan database file nyata.
`storage_ui_test.dart` memeriksa tampilan gagal membuka, gagal menyimpan, dan retry.
`application_flows_test.dart` menguji alur siswa–guru lengkap dan regresi layar kecil.
Hasil dan batas pengujian perangkat tercatat di [laporan pengujian alur](docs/pengujian-alur.md).
Pengujian APK pada Pixel 7a, perbaikan label aksesibilitas, dan runner Playwright
tercatat di [laporan Android fisik](docs/pengujian-android-2026-10-19.md).
