# Deklarasi Penggunaan AI dan Catatan Riwayat Prompt DevGuild

| Identitas | Keterangan |
| --- | --- |
| Nama | Arif Fakhry Maulana |
| NIM/NPM | 2413025048 |
| Kelas | PTI 2024B |
| Mata kuliah | Mobile Programming |
| Proyek | DevGuild — Inkubator Karya & Klinik Kode PPLG |
| Tanggal penyusunan | 19 Oktober 2026 |
| Repositori yang terkonfigurasi | https://github.com/codpor/DevGuild |

## 1. Pernyataan penggunaan AI

Proyek DevGuild memanfaatkan bantuan AI dalam peninjauan source dan penyusunan dokumentasi yang tercatat pada sesi ini. AI membantu membaca struktur aplikasi, menjelaskan logika, menyusun naskah video, dan menyiapkan deklarasi ini. Tanggung jawab atas pemahaman kode, pemeriksaan hasil, serta isi presentasi dan pengumpulan tetap berada pada pengembang.

Dokumen ini membedakan tiga jenis catatan:

- **Prompt asli:** kutipan pesan pengguna yang tersedia dalam percakapan sesi ini.
- **Ringkasan terdokumentasi:** kegiatan sebelumnya yang tercatat dalam dokumen proyek, tanpa kutipan percakapan asli.
- **Rekonstruksi:** contoh prompt yang disusun berdasarkan implementasi saat ini untuk menjelaskan studi kasus. Rekonstruksi tidak dinyatakan sebagai prompt yang pernah dikirim saat coding.

Catatan ini bukan ekspor lengkap seluruh percakapan sejak awal proyek. Riwayat coding terdahulu, keluaran awal AI, dan asal setiap baris kode belum dapat dipastikan dari bahan yang tersedia.

## 2. Alat dan cakupan bantuan

| Alat | Penggunaan yang dapat dipastikan | Batas pencatatan |
| --- | --- | --- |
| OpenAI Codex | Membaca file instruksi dan source, memetakan alur aplikasi, menyiapkan naskah video beserta dokumen Word, serta membuat deklarasi ini. | Kepastian berlaku untuk sesi yang tersedia; tidak otomatis membuktikan Codex menulis seluruh kode aplikasi. |

Git, Flutter analyzer, Flutter test, Playwright, Python, dan Microsoft Word disebut dalam dokumentasi sebagai alat pengembangan atau pemeriksaan. Alat tersebut tidak dicatat sebagai model AI. Penggunaan alat AI lain belum terverifikasi sehingga tidak ditambahkan sebagai fakta.

## 3. Riwayat prompt asli yang tersedia

Seluruh pesan di bagian ini berasal dari percakapan yang tersedia pada sesi penyusunan dokumentasi, tanggal 19 Oktober 2026. Urutan mengikuti percakapan; tidak ditambahkan jam yang tidak tercatat.

### P-01 — Permintaan naskah presentasi

**Prompt asli:**

### P-03 — Permintaan deklarasi dan catatan prompt

**Prompt asli:**

> buatkan catatan riwayat prompt proyek dalam dokumen AI_Declaration.md di folder docs

**Tujuan:** Mendokumentasikan penggunaan AI dan riwayat prompt proyek pada lokasi yang ditentukan pengguna.

**Tindakan dan hasil AI:** Codex menyusun dokumen ini berdasarkan pesan yang tersedia, catatan proyek, naskah video, serta rujukan source/test. Prompt asli dipisahkan dari ringkasan dan rekonstruksi.

**Artefak:** `docs/AI_Declaration.md`.

## 4. Ringkasan kegiatan proyek sebelum sesi ini

Bagian ini merangkum [catatan lanjutan](catatan-lanjutan.md) dan [indeks laporan](laporan/README.md). Dokumen tersebut mencatat kegiatan serta hasil, tetapi bukan transkrip prompt. Karena itu, uraian berikut tidak ditempatkan dalam tanda kutip sebagai ucapan asli pengguna dan tidak membuktikan alat AI yang dipakai pada setiap tahap.

| Tahap yang terdokumentasi | Kegiatan atau hasil | Rujukan |
| --- | --- | --- |
| Pengembangan prototype | Fondasi UI, alur siswa/guru, peran siswa, pemisahan provider/repository/routing, revisi karya, gambar, badge, dan pengelolaan akun. | [Matriks commit](laporan/sumber/matriks-commit.md) |
| Penyimpanan dan pengujian alur | Sembast lokal, alur karya ditolak–direvisi–disetujui, tiket dan jawaban terbaik, serta pemeriksaan layout dan hasil operasi. | [Pengujian alur](pengujian-alur.md) |
| Pengujian Android | Pengujian pada Pixel 7a, pemeriksaan penyimpanan setelah restart, serta perbaikan label aksesibilitas tombol. | [Pengujian Android](pengujian-android-2026-10-19.md) |
| Penyusunan laporan | Sembilan dokumen Word, screenshot per tahap, mockup dokumentasi, dan rekonsiliasi PRD/SRD dengan implementasi. | [Indeks laporan](laporan/README.md) |

Tanggal dan commit pada matriks menunjukkan perubahan repository. Data tersebut tidak digunakan untuk mengarang tanggal prompt atau menetapkan siapa penulis setiap baris.

## 5. Pemetaan peran manusia dan bantuan AI

| Bagian | Peran manusia yang tercatat / diperlukan | Bantuan AI yang terverifikasi | Status asal kode |
| --- | --- | --- | --- |
| Kebutuhan dokumentasi | Pengguna meminta naskah mengikuti file instruksi video. | Membaca instruksi, memilih struktur, dan menyusun narasi. | Naskah sesi ini disusun dengan bantuan AI. |
| Materi evaluasi AI | Pengguna menyerahkan pemilihan contoh kepada asisten. | Memilih studi kasus dari source dan memberi label rekonstruksi. | Contoh merupakan hasil penyusunan AI pada sesi ini. |
| Dokumen deklarasi | Pengguna menentukan nama berkas dan folder tujuan. | Merangkum bukti dan menulis dokumen ini. | Dokumen ini disusun dengan bantuan AI. |
| UI dan navigasi Flutter | Pengembang perlu memahami serta memverifikasi alurnya. | Source dibaca untuk menyusun penjelasan video. | Pembagian penulisan manual/AI saat coding belum terverifikasi. |
| Provider tiket dan karya | Pengembang perlu menjelaskan validasi, izin, perubahan state, dan poin. | Fungsi serta test ditinjau sebagai dasar bedah kode. | Peninjauan pada sesi ini tidak membuktikan AI menulis implementasi awal. |
| Penyimpanan lokal dan pengujian | Pengembang perlu menilai cakupan serta batas bukti pengujian. | Dokumentasi dan source dibaca untuk menghindari klaim fitur yang belum tersedia. | Kepengarangan implementasi/test terdahulu belum terverifikasi. |

Tidak ada modul yang dinyatakan **murni ditulis manual** tanpa bukti proses. Tidak dicantumkan persentase kontribusi manusia/AI karena tidak tersedia pengukuran atau catatan yang mendukungnya.

## 6. Studi kasus prompting untuk kode

Kedua prompt berikut adalah **rekonstruksi untuk penjelasan**, sebagaimana dicatat dalam naskah video. Ilustrasi keluaran awal menggambarkan kemungkinan saran yang salah, bukan kutipan keluaran AI historis. Penyesuaian teknis dijelaskan berdasarkan kode yang ada; pelaku perubahan manualnya belum terverifikasi.

### R-01 — Validasi tiket dan penanganan hasil operasi

**Contoh prompt rekonstruksi:**

> Tinjau alur Kirim Tiket pada clinic_tab.dart dan TicketProvider.addTicket. Syaratnya: judul/deskripsi kosong atau hanya spasi harus ditolak; ketika Failure, formulir tetap terbuka, draft tetap tersedia, dan tidak boleh muncul pesan sukses atau poin tambahan. Tunjukkan lokasi pemeriksaan pada UI dan provider, lalu usulkan skenario pengujiannya.

**Ilustrasi keluaran awal yang perlu dikritisi:** UI memanggil `addTicket(...)`, langsung menutup formulir, dan menampilkan sukses tanpa memeriksa hasil provider. Alur tersebut berisiko menampilkan keberhasilan ketika input ditolak.

**Penyesuaian yang terlihat pada implementasi:** `TicketProvider.addTicket` memeriksa akun/pemilik, field wajib, serta ID sebelum menambahkan tiket dan poin. `Validators.validateRequired` menggunakan `trim().isEmpty`. Handler UI memeriksa `Failure<TicketModel>`, menampilkan `submitError`, dan menghentikan jalur sukses dengan `return`.

**Bukti:** [TicketProvider](../lib/providers/ticket_provider.dart), [validator](../lib/utils/validators.dart), [formulir Klinik](../lib/screens/siswa/clinic_tab.dart), dan test `whitespace ticket is rejected visibly without false success or points` pada [pengujian alur UI](../test/application_flows_test.dart).

**Pelajaran:** Prompt yang menyebut kondisi gagal, efek pada data/poin, dan respons UI lebih mudah dievaluasi daripada permintaan umum “buatkan fitur tiket”.

### R-02 — Izin guru dan pencegahan poin berulang

**Contoh prompt rekonstruksi:**

> Tinjau ProjectProvider.validateProject. Pastikan hanya guru aktif dapat meninjau karya Pending, pemanggilan ulang tidak menambah poin, dan penolakan tidak memberi poin persetujuan. Jelaskan urutan pemeriksaan dan cocokkan dengan test pada project_provider_test.dart. Jangan memindahkan aturan izin hanya ke widget.

**Ilustrasi keluaran awal yang perlu dikritisi:** Tombol review hanya disembunyikan dari siswa, tetapi provider tidak memeriksa izin; atau poin diberikan setiap kali parameter `approved` bernilai true tanpa memeriksa status karya.

**Penyesuaian yang terlihat pada implementasi:** `validateProject` memeriksa `canManageStudents`, keberadaan karya, dan status review sebelum mutasi. Karya yang sudah ditinjau ditolak dari proses review ulang. Persetujuan menambahkan 50 poin satu kali dalam alur ini; penolakan tidak memberi poin persetujuan.

**Bukti:** [ProjectProvider](../lib/providers/project_provider.dart), [AuthProvider](../lib/providers/auth_provider.dart), serta test `only teachers can validate projects` dan `approval awards points once and cannot become rejected` pada [pengujian provider karya](../test/project_provider_test.dart).

**Pelajaran:** Saran AI perlu diperiksa pada lapisan logika bisnis, termasuk hak akses dan efek pemanggilan berulang, bukan hanya pada tampilan tombol.

## 7. Kendala bantuan AI yang benar-benar teramati

Pada penyusunan naskah, perintah Python buatan asisten untuk mengekstrak teks PDF sempat gagal dengan `UnicodeEncodeError` karena encoding keluaran console tidak dapat merepresentasikan sebagian karakter dokumen. Asisten kemudian menjalankan Python dengan opsi `-X utf8` dan berhasil membaca tiga halaman instruksi.

Pemeriksaan awal dokumen Word juga sempat gagal pada pencocokan penanda waktu yang memuat tanda pisah Unicode. Pemeriksaan diulang dengan penanda yang tidak terpengaruh pengiriman karakter tersebut, lalu isi Markdown dibandingkan dengan hasil baca ulang DOCX. Pemeriksaan paket DOCX dan pelestarian teks berhasil.

Kedua koreksi itu dilakukan oleh asisten AI pada sesi ini. Keduanya tidak dinyatakan sebagai perbaikan manual mahasiswa atau sebagai bug aplikasi Flutter. Contoh ini menunjukkan bahwa perintah dan pemeriksaan yang dihasilkan AI tetap dapat mengalami kesalahan teknis.

## 8. Verifikasi dan keterbatasan

- Penjelasan modul dicocokkan dengan source dan test yang dirujuk. Penyusunan deklarasi ini tidak mengubah source aplikasi atau menjalankan ulang test Flutter.
- Hasil 151 test lulus dan pengujian Android berasal dari laporan pengujian sebelumnya, bukan hasil baru pada sesi deklarasi.
- Implementasi memakai Sembast lokal; backend PHP/MySQL dan sinkronisasi antarperangkat masih merupakan rencana. Deklarasi ini tidak mengubah status implementasi tersebut.
- Belum tersedia transkrip lengkap prompt coding terdahulu, keluaran awal AI, atau bukti pembagian kepengarangan per baris. Rekonstruksi dan Git history tidak menggantikan bukti tersebut.
- Untuk memenuhi seluruh butir panduan UTS tentang pengalaman coding dengan AI, catatan dapat dilengkapi dengan prompt asli, keluaran awal, bagian kode yang dibantu AI, serta perbaikan yang benar-benar dilakukan manual. Sampai bukti itu ada, dokumen ini tidak menyatakan persyaratan historis tersebut sudah terpenuhi.

## 9. Pemeliharaan catatan berikutnya

Untuk penggunaan AI selanjutnya, simpan tanggal, nama alat, prompt asli, ringkasan keluaran awal, berkas/fungsi terdampak, keputusan menerima atau menolak saran, penyesuaian manual beserta pelakunya, serta hasil pemeriksaan. Referensikan commit jika tersedia, tanpa menganggap commit sendiri membuktikan asal kode.

Dokumen ini disimpan pada `docs/AI_Declaration.md` sesuai permintaan pengguna. Panduan video menyebut nama `AI_DECLARATION.md`; sesuaikan nama dan lokasi pada paket pengumpulan jika penilai mensyaratkan nama tersebut secara persis.
