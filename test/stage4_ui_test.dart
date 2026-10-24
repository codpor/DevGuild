import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:devguild/models/local_image.dart';
import 'package:devguild/models/models.dart';
import 'package:devguild/providers/auth_provider.dart';
import 'package:devguild/providers/project_provider.dart';
import 'package:devguild/providers/ticket_provider.dart';
import 'package:devguild/providers/role_provider.dart';
import 'package:devguild/repositories/mock_repository.dart';
import 'package:devguild/screens/siswa/clinic_tab.dart';
import 'package:devguild/screens/siswa/profile_tab.dart';
import 'package:devguild/screens/reply_reports_screen.dart';
import 'package:devguild/screens/guru/student_detail_screen.dart';

void main() {
  late MockRepository repo;
  late AuthProvider auth;
  late TicketProvider tickets;
  late ProjectProvider projects;
  late RoleProvider roles;
  late LocalImage image;
  setUp(() {
    repo = MockRepository();
    auth = AuthProvider(repo);
    tickets = TicketProvider(repo, auth);
    projects = ProjectProvider(repo, auth);
    roles = RoleProvider(repo, auth);
    image = LocalImage(
      name: 'bukti.png',
      bytes: File('test/fixtures/images/landscape.png').readAsBytesSync(),
    );
  });
  tearDown(() {
    roles.dispose();
    projects.dispose();
    tickets.dispose();
    auth.dispose();
  });
  Future<void> show(
    WidgetTester tester,
    Widget screen, {
    Size size = const Size(390, 844),
    double scale = 1,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider.value(value: tickets),
          ChangeNotifierProvider.value(value: projects),
          ChangeNotifierProvider.value(value: roles),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: screen,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> fill(WidgetTester tester, String label, String value) async {
    final field = find.widgetWithText(TextField, label);
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.enterText(field, value);
    await tester.pumpAndSettle();
  }

  Finder confirm(String label) => find.descendant(
    of: find.byType(AlertDialog),
    matching: find.widgetWithText(ElevatedButton, label),
  );

  testWidgets(
    'ticket form retains the image on validation error then opens a zoomable attachment',
    (tester) async {
      auth.login('2202', 'password123');
      await show(tester, ClinicTab(pickTicketImage: () async => image));
      await tap(tester, find.text('Buat Tiket'));
      await tap(tester, find.text('Pilih Gambar'));
      expect(find.text('bukti.png'), findsOneWidget);
      await tap(tester, find.text('Kirim Tiket'));
      expect(find.text('bukti.png'), findsOneWidget);
      expect(repo.getAllTickets().length, 4);
      await fill(tester, 'Judul Error', 'Gambar tiket');
      await fill(tester, 'Deskripsi Masalah', 'Periksa bukti error ini.');
      await tap(tester, find.text('Kirim Tiket'));
      final saved = repo.getAllTickets().first;
      expect(saved.attachment!.bytes, image.bytes);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Gambar tiket'));
      await tap(tester, find.text('Buka Lampiran'));
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(find.text('Lampiran Tiket'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('ticket cannot submit while the picker is in progress', (
    tester,
  ) async {
    final gate = Completer<LocalImage?>();
    auth.login('2202', 'password123');
    await show(tester, ClinicTab(pickTicketImage: () => gate.future));
    await tap(tester, find.text('Buat Tiket'));
    await tester.ensureVisible(find.text('Pilih Gambar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih Gambar'));
    await tester.pump();
    expect(
      tester
          .widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Kirim Tiket'),
          )
          .onPressed,
      isNull,
    );
    gate.complete(image);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Kirim Tiket'),
          )
          .onPressed,
      isNotNull,
    );
  });
  testWidgets(
    'mentee reports and teacher removes with feedback visible in reporter history',
    (tester) async {
      auth.login('2202', 'password123');
      await show(tester, TicketDetailScreen(ticket: repo.getTicketById('t1')!));
      await tap(tester, find.text('Laporkan Balasan'));
      await tap(tester, find.text('Kirim Laporan'));
      expect(repo.getAllReplyReports(), isEmpty);
      await fill(tester, 'Alasan laporan', 'Tidak relevan dengan error.');
      await tap(tester, find.text('Kirim Laporan'));
      expect(find.text('Laporanmu: Menunggu Review'), findsOneWidget);
      expect(find.text('Laporkan Balasan'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      auth.login('9999', 'admin123');
      await show(tester, const ReplyReportsScreen());
      await tap(tester, find.widgetWithText(ElevatedButton, 'Hapus dan Tegur'));
      await tap(tester, confirm('Hapus dan Tegur'));
      expect(
        repo.getAllReplyReports().single.status,
        ReplyReportStatus.pending,
      );
      await fill(tester, 'Catatan guru', 'Perbaiki relevansi jawaban.');
      await tap(tester, confirm('Hapus dan Tegur'));
      expect(repo.getTicketById('t1')!.replies, isEmpty);
      expect(repo.getTicketById('t1')!.status, TicketStatus.open);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      auth.login('2202', 'password123');
      await show(tester, const ReplyReportsScreen());
      expect(find.text('Balasan Dihapus'), findsOneWidget);
      expect(
        find.text('Catatan guru: Perbaiki relevansi jawaban.'),
        findsOneWidget,
      );
      expect(find.text('Tidak relevan dengan error.'), findsNothing);
      expect(
        find.text('Alasan laporan: Tidak relevan dengan error.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'teacher revokes access through student detail and student reads the reason',
    (tester) async {
      auth.login('9999', 'admin123');
      await show(tester, const StudentDetailScreen(studentId: 'u3'));
      await tap(tester, find.text('Cabut Akses Mentor'));
      await tap(tester, find.widgetWithText(ElevatedButton, 'Cabut Akses'));
      expect(repo.getUserById('u3')!.activeRole, UserRole.mentor);
      await fill(tester, 'Alasan pencabutan', 'Tinjau kualitas balasan.');
      await tap(tester, find.widgetWithText(ElevatedButton, 'Cabut Akses'));
      expect(find.text('Peran aktif: Mentee'), findsOneWidget);
      expect(find.text('Riwayat Pencabutan Akses'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      auth.login('2201', 'password123');
      await show(tester, const ProfileTab());
      expect(
        find.textContaining('Alasan: Tinjau kualitas balasan.'),
        findsOneWidget,
      );
      expect(auth.canReplyToTicket(), isFalse);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('mentor can read an entire teacher warning with large text', (
    tester,
  ) async {
    auth.login('2202', 'password123');
    tickets.reportReply('t1', 'r1', 'Review');
    auth.login('9999', 'admin123');
    final note = List.filled(
      12,
      'Perbaiki penjelasan agar relevan dengan masalah siswa.',
    ).join(' ');
    tickets.reviewReport(
      tickets.pendingReports.single.id,
      removeReply: true,
      feedback: note,
    );
    auth.login('2201', 'password123');
    await show(tester, const ProfileTab(), scale: 2);
    final text = find.textContaining('Catatan guru Budi Santoso');
    await tester.scrollUntilVisible(
      text,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(text).height, greaterThan(80));
    expect(tester.takeException(), isNull);
  });
  for (final size in [const Size(360, 760), const Size(800, 360)]) {
    testWidgets('ticket image form fits large text at $size', (tester) async {
      auth.login('2202', 'password123');
      await show(
        tester,
        ClinicTab(pickTicketImage: () async => image),
        size: size,
        scale: 2,
      );
      await tap(tester, find.text('Buat Tiket'));
      await fill(tester, 'Judul Error', 'Gambar besar');
      await fill(tester, 'Deskripsi Masalah', 'Deskripsi masalah.');
      await tap(tester, find.text('Pilih Gambar'));
      await tap(tester, find.text('Kirim Tiket'));
      expect(repo.getAllTickets().first.attachment!.name, 'bukti.png');
      expect(tester.takeException(), isNull);
    });
    testWidgets('new report and revocation forms fit large fonts at $size', (
      tester,
    ) async {
      auth.login('2202', 'password123');
      tickets.reportReply(
        't1',
        'r1',
        'Alasan yang cukup panjang untuk ditinjau.',
      );
      auth.login('9999', 'admin123');
      await show(tester, const ReplyReportsScreen(), size: size, scale: 2);
      await tap(tester, find.widgetWithText(ElevatedButton, 'Hapus dan Tegur'));
      expect(tester.takeException(), isNull);
      await fill(tester, 'Catatan guru', 'Perbaiki kualitas.');
      await tap(tester, confirm('Hapus dan Tegur'));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await show(
        tester,
        const StudentDetailScreen(studentId: 'u3'),
        size: size,
        scale: 2,
      );
      await tap(tester, find.text('Cabut Akses Mentor'));
      await fill(tester, 'Alasan pencabutan', 'Evaluasi.');
      await tap(tester, find.widgetWithText(ElevatedButton, 'Cabut Akses'));
      expect(repo.getUserById('u3')!.activeRole, UserRole.mentee);
      expect(tester.takeException(), isNull);
    });
  }
}
