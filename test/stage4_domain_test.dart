import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:devguild/models/local_image.dart';
import 'package:devguild/models/models.dart';
import 'package:devguild/providers/auth_provider.dart';
import 'package:devguild/providers/ticket_provider.dart';
import 'package:devguild/providers/role_provider.dart';
import 'package:devguild/repositories/mock_repository.dart';
import 'package:devguild/repositories/local_repository.dart';
import 'package:devguild/storage/app_state_codec.dart';
import 'package:devguild/storage/state_store.dart';
import 'package:devguild/utils/result.dart';
import 'package:devguild/utils/record_id.dart';

import 'support/state_store_stub.dart';

void main() {
  test('record IDs remain unique when timestamp clock repeats', () {
    expect(
      newRecordId('rr', ['rr42', 'rr42-1', 'rr42-2'], timestamp: 42),
      'rr42-3',
    );
    expect(newRecordId('report', ['rr42'], timestamp: 42), 'report42');
  });
  late MockRepository repo;
  late AuthProvider auth;
  late TicketProvider tickets;
  late RoleProvider roles;
  setUp(() {
    repo = MockRepository();
    auth = AuthProvider(repo);
    tickets = TicketProvider(repo, auth);
    roles = RoleProvider(repo, auth);
  });
  tearDown(() {
    roles.dispose();
    tickets.dispose();
    auth.dispose();
  });
  void login(String nis) => expect(
    auth.login(nis, nis == '9999' ? 'admin123' : 'password123'),
    isA<Success<UserModel>>(),
  );
  ReplyReportModel report() {
    login('2202');
    return (tickets.reportReply(
      't1',
      'r1',
      'Jawaban perlu ditinjau.',
    ) as Success<ReplyReportModel>).data;
  }

  TicketModel ticket({LocalImage? attachment}) => TicketModel(
    id: 'stage4-ticket',
    authorId: auth.currentUser!.id,
    authorName: auth.currentUser!.name,
    authorKelas: auth.currentUser!.kelas,
    title: 'Bukti error',
    description: 'Deskripsi',
    attachment: attachment,
    createdAt: DateTime.now(),
  );

  test('ticket attachment is optional and does not change ticket rewards', () {
    login('2202');
    final image = LocalImage(
      name: 'proof.png',
      bytes: File('test/fixtures/images/landscape.png').readAsBytesSync(),
    );
    final points = auth.currentUser!.poin;
    expect(
      tickets.addTicket(ticket(attachment: image)),
      isA<Success<TicketModel>>(),
    );
    expect(repo.getTicketById('stage4-ticket')!.attachment!.bytes, image.bytes);
    expect(auth.currentUser!.poin, points + TicketProvider.poinCreateTicket);
    expect(repo.getTicketById('t2')!.attachment, isNull);
  });
  test(
    'empty and oversized attachments cannot award points or create a ticket',
    () {
      login('2202');
      final points = auth.currentUser!.poin;
      for (final bytes in [Uint8List(0), Uint8List(5 * 1024 * 1024 + 1)]) {
        expect(
          tickets.addTicket(
            ticket(
              attachment: LocalImage(name: 'invalid.png', bytes: bytes),
            ),
          ),
          isA<Failure<TicketModel>>(),
        );
      }
      expect(auth.currentUser!.poin, points);
      expect(repo.getTicketById('stage4-ticket'), isNull);
    },
  );
  test('mentee report keeps a snapshot without deleting, solving or awarding points', () {
    final r = report();
    expect(r.replyContent, repo.getTicketById('t1')!.replies.single.content);
    expect(r.reporterId, 'u4');
    expect(r.authorId, 'u3');
    expect(r.status, ReplyReportStatus.pending);
    expect(repo.getTicketById('t1')!.status, TicketStatus.solved);
    expect(repo.getUserById('u4')!.poin, 80);
  });
  for (final nis in ['1001', '1003', '9999']) {
    test(
      '$nis cannot report a reply or review another report as a student',
      () {
        final r = report();
        login(nis);
        expect(
          tickets.reportReply('t1', 'r1', 'Reason'),
          isA<Failure<ReplyReportModel>>(),
        );
        if (nis != '9999') {
          expect(
            tickets.reviewReport(r.id, removeReply: true, feedback: 'Review'),
            isA<Failure<ReplyReportModel>>(),
          );
          expect(tickets.pendingReports, isEmpty);
        }
      },
    );
  }
  test(
    'blank reason, own reply, teacher reply and missing reply are rejected',
    () {
      login('2202');
      expect(
        tickets.reportReply('t1', 'r1', '  '),
        isA<Failure<ReplyReportModel>>(),
      );
      final t = repo.getTicketById('t1')!;
      for (final id in ['u4', 'u1']) {
        t.replies.add(
          ReplyModel(
            id: id,
            authorId: id,
            authorName: 'Author',
            authorRole: UserRole.mentor,
            content: 'Test',
            createdAt: DateTime.now(),
          ),
        );
        expect(
          tickets.reportReply(t.id, id, 'Reason'),
          isA<Failure<ReplyReportModel>>(),
        );
      }
      expect(
        tickets.reportReply('missing', 'missing', 'Reason'),
        isA<Failure<ReplyReportModel>>(),
      );
      expect(repo.getAllReplyReports(), isEmpty);
    },
  );
  test('reports are scoped to the reporter except for teachers', () {
    report();
    login('2204');
    expect(tickets.visibleReports, isEmpty);
    expect(
      tickets.reportReply('t1', 'r1', 'Other report'),
      isA<Success<ReplyReportModel>>(),
    );
    expect(tickets.visibleReports.length, 1);
    login('1001');
    expect(tickets.visibleReports, isEmpty);
    login('9999');
    expect(tickets.visibleReports.length, 2);
    auth.logout();
    expect(tickets.visibleReports, isEmpty);
  });
  test(
    'teacher must leave a review note; dismissed report retains the reply',
    () {
      final r = report();
      login('9999');
      expect(
        tickets.reviewReport(r.id, removeReply: false, feedback: ' '),
        isA<Failure<ReplyReportModel>>(),
      );
      expect(r.status, ReplyReportStatus.pending);
      expect(
        tickets.reviewReport(r.id, removeReply: false, feedback: ' Relevan. '),
        isA<Success<ReplyReportModel>>(),
      );
      expect(r.status, ReplyReportStatus.dismissed);
      expect(r.feedback, 'Relevan.');
      expect(r.reviewerId, 'u1');
      expect(r.reviewedAt, isNotNull);
      expect(repo.getTicketById('t1')!.replies.single.isAccepted, isTrue);
      expect(
        tickets.reviewReport(r.id, removeReply: true, feedback: 'Again'),
        isA<Failure<ReplyReportModel>>(),
      );
      login('2202');
      expect(
        tickets.reportReply('t1', 'r1', 'Again'),
        isA<Failure<ReplyReportModel>>(),
      );
    },
  );
  test('removing accepted reply reopens ticket, closes related reports and warns once', () {
    final r = report();
    login('2204');
    tickets.reportReply('t1', 'r1', 'Second reporter');
    final points = repo.getUserById('u3')!.poin;
    login('9999');
    expect(
      tickets.reviewReport(
        r.id,
        removeReply: true,
        feedback: 'Perbaiki jawaban.',
      ),
      isA<Success<ReplyReportModel>>(),
    );
    expect(repo.getTicketById('t1')!.replies, isEmpty);
    expect(repo.getTicketById('t1')!.status, TicketStatus.open);
    expect(
      repo.getAllReplyReports().every(
        (x) => x.status == ReplyReportStatus.removed,
      ),
      isTrue,
    );
    expect(
      repo
          .getUserById('u3')!
          .activities
          .where((x) => x.title == 'Teguran Balasan')
          .length,
      1,
    );
    expect(repo.getUserById('u3')!.poin, points);
    expect(r.replyContent, isNotEmpty);
  });
  test(
    'accepted reply removal returns inProgress when another reply remains',
    () {
      final r = report();
      repo
          .getTicketById('t1')!
          .replies
          .add(
            ReplyModel(
              id: 'remaining',
              authorId: 'u2',
              authorName: 'Mentor',
              content: 'Other',
              createdAt: DateTime.now(),
            ),
          );
      login('9999');
      tickets.reviewReport(r.id, removeReply: true, feedback: 'Review');
      expect(repo.getTicketById('t1')!.status, TicketStatus.inProgress);
    },
  );
  test(
    'teacher can review a snapshot after moderator has already removed reply',
    () {
      final r = report();
      login('1003');
      expect(tickets.deleteReply('t1', 'r1'), isA<Success<TicketModel>>());
      expect(repo.getTicketById('t1')!.status, TicketStatus.open);
      login('9999');
      expect(
        tickets.reviewReport(
          r.id,
          removeReply: true,
          feedback: 'Sudah ditangani.',
        ),
        isA<Success<ReplyReportModel>>(),
      );
      expect(r.status, ReplyReportStatus.removed);
      expect(r.replyContent, isNotEmpty);
    },
  );
  for (final nis in ['2202', '1001', '1003']) {
    test('$nis cannot revoke mentor access', () {
      login(nis);
      expect(
        roles.revokeAccess('u3', 'Reason'),
        isA<Failure<RoleRevocationModel>>(),
      );
      expect(repo.getUserById('u3')!.activeRole, UserRole.mentor);
    });
  }
  test('teacher revocation requires a reason and a privileged student', () {
    login('9999');
    expect(roles.revokeAccess('u3', ' '), isA<Failure<RoleRevocationModel>>());
    for (final id in ['u1', 'u4', 'missing']) {
      expect(
        roles.revokeAccess(id, 'Reason'),
        isA<Failure<RoleRevocationModel>>(),
      );
    }
    expect(repo.getAllRoleRevocations(), isEmpty);
  });
  test('revocation immediately blocks a stale reply draft and retains portfolio and points', () {
    final studentAuth = AuthProvider(repo)..login('2201', 'password123');
    final studentTickets = TicketProvider(repo, studentAuth);
    addTearDown(studentTickets.dispose);
    addTearDown(studentAuth.dispose);
    final user = studentAuth.currentUser!;
    final points = user.poin;
    final projects = repo.getValidatedProjectCount(user.id);
    login('9999');
    expect(
      roles.revokeAccess(user.id, ' Review ulang. '),
      isA<Success<RoleRevocationModel>>(),
    );
    expect(studentAuth.canReplyToTicket(), isFalse);
    expect(
      studentTickets.addReply(
        't2',
        ReplyModel(
          id: 'stale',
          authorId: user.id,
          authorName: user.name,
          authorRole: UserRole.mentor,
          content: 'Draft',
          createdAt: DateTime.now(),
        ),
      ),
      isA<Failure<ReplyModel>>(),
    );
    expect(user.poin, points);
    expect(repo.getValidatedProjectCount(user.id), projects);
    expect(roles.revocationsFor(user.id).single.reason, 'Review ulang.');
    expect(
      roles.revokeAccess(user.id, 'Again'),
      isA<Failure<RoleRevocationModel>>(),
    );
  });
  test('moderator revocation also removes moderation and cancels pending approvals', () {
    repo.addRoleRequest(
      RoleRequestModel(
        id: 'old',
        userId: 'u5',
        userName: 'Mod',
        userKelas: 'XII',
        requestedRole: UserRole.mentor,
        createdAt: DateTime.now(),
      ),
    );
    login('9999');
    roles.revokeAccess('u5', 'Review');
    expect(repo.getRoleRequestById('old')!.status, RoleRequestStatus.rejected);
    expect(roles.approveRoleRequest('old'), isA<Failure<RoleRequestModel>>());
    login('1003');
    expect(auth.canReplyToTicket(), isFalse);
    expect(auth.canModerateTicket(), isFalse);
  });
  test(
    'revoked mentor must apply again and wait for a new teacher approval',
    () {
      login('9999');
      roles.revokeAccess('u3', 'Review');
      login('2201');
      expect(roles.getUnresolvedRevocation('u3'), isNotNull);
      final request = (roles.submitRoleRequest(
        UserRole.mentor,
      ) as Success<RoleRequestModel>).data;
      expect(auth.canReplyToTicket(), isFalse);
      expect(
        roles.approveRoleRequest(request.id),
        isA<Failure<RoleRequestModel>>(),
      );
      login('9999');
      expect(
        roles.approveRoleRequest(request.id),
        isA<Success<RoleRequestModel>>(),
      );
      login('2201');
      expect(auth.canReplyToTicket(), isTrue);
      expect(roles.getUnresolvedRevocation('u3'), isNull);
      final restored = AppStateCodec.decode(AppStateCodec.encode(repo.state));
      expect(restored.roleRevocations.single.restoredByRequestId, request.id);
    },
  );
  test('schema 1 migrates with empty additions and preserves existing images and records', () async {
    final image = LocalImage(
      name: 'existing.png',
      bytes: File('test/fixtures/images/landscape.png').readAsBytesSync(),
    );
    repo.getUserById('u3')!.profilePhoto = image;
    repo.state.projects.first.screenshot = image;
    final original = AppStateCodec.encode(repo.state);
    original['schemaVersion'] = 1;
    original.remove('replyReports');
    original.remove('roleRevocations');
    for (final t in original['tickets'] as List) {
      (t as Map).remove('attachment');
    }
    final store = StateStoreStub()..saved = StoredState(1, original);
    final local = await LocalRepository.open(store: store);
    expect(local.getAllTickets().length, repo.getAllTickets().length);
    expect(local.getAllReplyReports(), isEmpty);
    expect(local.getAllRoleRevocations(), isEmpty);
    expect(local.getUserById('u3')!.profilePhoto!.bytes, image.bytes);
    expect(local.getAllProjects().first.screenshot!.bytes, image.bytes);
    local.markChanged();
    await local.flush();
    expect(store.saved!.data['schemaVersion'], 2);
    await local.close();
  });
  test('attachment, reviewed snapshot, warning and revoked access survive reopening', () async {
    final r = report();
    login('9999');
    tickets.reviewReport(
      r.id,
      removeReply: true,
      feedback: 'Persistent warning',
    );
    roles.revokeAccess('u3', 'Persistent revocation');
    login('2202');
    tickets.addTicket(
      ticket(
        attachment: LocalImage(
          name: 'proof.png',
          bytes: File('test/fixtures/images/landscape.png').readAsBytesSync(),
        ),
      ),
    );
    final store = StateStoreStub()
      ..saved = StoredState(1, AppStateCodec.encode(repo.state));
    final local = await LocalRepository.open(store: store);
    expect(local.getTicketById('stage4-ticket')!.attachment!.name, 'proof.png');
    expect(
      local.getTicketById('stage4-ticket')!.attachment!.bytes,
      repo.getTicketById('stage4-ticket')!.attachment!.bytes,
    );
    expect(local.getAllReplyReports().single.feedback, 'Persistent warning');
    expect(local.getAllReplyReports().single.reviewedAt, isNotNull);
    expect(local.getAllReplyReports().single.replyContent, isNotEmpty);
    expect(
      local.getAllRoleRevocations().single.reason,
      'Persistent revocation',
    );
    expect(local.getUserById('u3')!.activeRole, UserRole.mentee);
    expect(
      local.getUserById('u3')!.activities.first.title,
      'Akses Dicabut Guru',
    );
    await local.close();
  });
  test(
    'provider actions autosave new moderation records and attachment together',
    () async {
      final store = StateStoreStub();
      final local = await LocalRepository.open(store: store);
      final a = AuthProvider(local);
      final t = TicketProvider(local, a);
      final r = RoleProvider(local, a);
      a.login('2202', 'password123');
      final user = a.currentUser!;
      final image = LocalImage(
        name: 'autosave.png',
        bytes: File('test/fixtures/images/landscape.png').readAsBytesSync(),
      );
      t.addTicket(
        TicketModel(
          id: 'autosave-ticket',
          authorId: user.id,
          authorName: user.name,
          authorKelas: user.kelas,
          title: 'Autosave attachment',
          description: 'Proof',
          attachment: image,
          createdAt: DateTime.now(),
        ),
      );
      final report = (t.reportReply(
        't1',
        'r1',
        'Reason',
      ) as Success<ReplyReportModel>).data;
      a.login('9999', 'admin123');
      t.reviewReport(
        report.id,
        removeReply: true,
        feedback: 'Autosaved warning',
      );
      r.revokeAccess('u3', 'Autosaved revocation');
      await local.flush();
      r.dispose();
      t.dispose();
      a.dispose();
      await local.close();
      final reopened = await LocalRepository.open(store: store);
      expect(
        reopened.getTicketById('autosave-ticket')!.attachment!.bytes,
        image.bytes,
      );
      expect(
        reopened.getAllReplyReports().single.status,
        ReplyReportStatus.removed,
      );
      expect(
        reopened.getAllRoleRevocations().single.reason,
        'Autosaved revocation',
      );
      expect(reopened.getUserById('u3')!.activeRole, UserRole.mentee);
      await reopened.close();
    },
  );
  test('corrupt schema 2 cannot silently discard report history', () async {
    final data = AppStateCodec.encode(repo.state)..remove('replyReports');
    final store = StateStoreStub()..saved = StoredState(2, data);
    await expectLater(
      LocalRepository.open(store: store),
      throwsA(isA<TypeError>()),
    );
    expect(store.writes, 0);
  });
}
