import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:devguild/models/local_image.dart';
import 'package:devguild/models/models.dart';
import 'package:devguild/storage/firestore_codec.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sampleImage = LocalImage(
    name: 'sample.png',
    bytes: Uint8List.fromList([137, 80, 78, 71, 1, 2, 3, 4]),
  );

  group('FirestoreCodec round-trip', () {
    test('encodes and decodes UserModel with image and activities', () {
      final time = DateTime.utc(2026, 12, 8, 10, 30);
      final user = UserModel(
        id: 'u10',
        nis: '2401',
        password: 'hashed-password',
        name: 'Alya Putri',
        kelas: 'XI PPLG 1',
        role: 'Siswa',
        profilePhoto: sampleImage,
        isActive: true,
        activeRole: UserRole.moderator,
        poin: 180,
        ticketsCreated: 4,
        ticketsAnswered: 12,
        badges: ['first_project', 'helper'],
        likedProjects: {'p1', 'p2'},
        activities: [
          ActivityItem(
            title: 'Naik Peran',
            description: 'Disetujui menjadi Moderator',
            time: time,
            icon: 'role',
          ),
        ],
      );

      final encoded = FirestoreCodec.encodeUser(user);
      expect(encoded['profilePhoto'], isA<Map<String, dynamic>>());
      expect((encoded['profilePhoto'] as Map)['bytes'], isA<Blob>());

      final decoded = FirestoreCodec.decodeUser('u10', encoded);
      expect(decoded.id, 'u10');
      expect(decoded.nis, '2401');
      expect(decoded.password, 'hashed-password');
      expect(decoded.name, 'Alya Putri');
      expect(decoded.kelas, 'XI PPLG 1');
      expect(decoded.role, 'Siswa');
      expect(decoded.isActive, isTrue);
      expect(decoded.activeRole, UserRole.moderator);
      expect(decoded.poin, 180);
      expect(decoded.ticketsCreated, 4);
      expect(decoded.ticketsAnswered, 12);
      expect(decoded.badges, ['first_project', 'helper']);
      expect(decoded.likedProjects, {'p1', 'p2'});
      expect(decoded.profilePhoto?.name, 'sample.png');
      expect(decoded.profilePhoto?.bytes, sampleImage.bytes);
      expect(decoded.activities, hasLength(1));
      expect(decoded.activities.first.title, 'Naik Peran');
      expect(decoded.activities.first.time.toUtc(), time);
    });

    test('encodes and decodes TicketModel with attachment and replies', () {
      final createdAt = DateTime.utc(2026, 12, 8, 9, 0);
      final replyAt = DateTime.utc(2026, 12, 8, 9, 15);
      final ticket = TicketModel(
        id: 't99',
        authorId: 'u2',
        authorName: 'Budi',
        authorKelas: 'X PPLG 2',
        title: 'Null check error',
        description: 'Error saat buka detail',
        errorCode: 'Null check operator used on a null value',
        category: 'Flutter',
        attachment: sampleImage,
        status: TicketStatus.solved,
        createdAt: createdAt,
        replies: [
          ReplyModel(
            id: 'r10',
            authorId: 'u3',
            authorName: 'Arif',
            authorRole: UserRole.mentor,
            content: 'Tambahkan guard null sebelum akses.',
            createdAt: replyAt,
            isAccepted: true,
          ),
        ],
      );

      final encoded = FirestoreCodec.encodeTicket(ticket);
      final decoded = FirestoreCodec.decodeTicket('t99', encoded);

      expect(decoded.id, 't99');
      expect(decoded.status, TicketStatus.solved);
      expect(decoded.createdAt.toUtc(), createdAt);
      expect(decoded.attachment?.name, 'sample.png');
      expect(decoded.attachment?.bytes, sampleImage.bytes);
      expect(decoded.replies, hasLength(1));
      expect(decoded.replies.first.authorRole, UserRole.mentor);
      expect(decoded.replies.first.isAccepted, isTrue);
      expect(decoded.replies.first.createdAt.toUtc(), replyAt);
    });

    test('encodes and decodes ProjectModel', () {
      final createdAt = DateTime.utc(2026, 12, 8, 8, 0);
      final project = ProjectModel(
        id: 'p20',
        authorId: 'u2',
        authorName: 'Budi',
        authorKelas: 'X PPLG 2',
        title: 'Kasir Flutter',
        description: 'Aplikasi POS offline-first',
        category: 'Mobile App',
        linkAkses: 'https://example.com',
        linkGithub: 'https://github.com/example/pos',
        teamMembers: ['Budi', 'Siti'],
        teknologi: ['Flutter', 'Sembast'],
        screenshot: sampleImage,
        isValidated: false,
        isRejected: true,
        guruFeedback: 'Perbaiki tampilan struk.',
        createdAt: createdAt,
        likes: 7,
      );

      final encoded = FirestoreCodec.encodeProject(project);
      final decoded = FirestoreCodec.decodeProject('p20', encoded);

      expect(decoded.id, 'p20');
      expect(decoded.teamMembers, ['Budi', 'Siti']);
      expect(decoded.teknologi, ['Flutter', 'Sembast']);
      expect(decoded.screenshot?.bytes, sampleImage.bytes);
      expect(decoded.isValidated, isFalse);
      expect(decoded.isRejected, isTrue);
      expect(decoded.guruFeedback, 'Perbaiki tampilan struk.');
      expect(decoded.likes, 7);
      expect(decoded.createdAt.toUtc(), createdAt);
    });

    test('encodes and decodes RoleRequestModel, ReplyReportModel, and RoleRevocationModel', () {
      final time = DateTime.utc(2026, 12, 8, 11, 0);
      final reviewedAt = DateTime.utc(2026, 12, 8, 12, 0);

      final request = RoleRequestModel(
        id: 'req1',
        userId: 'u2',
        userName: 'Budi',
        userKelas: 'X PPLG 2',
        requestedRole: UserRole.mentor,
        createdAt: time,
        status: RoleRequestStatus.approved,
        feedback: 'Memenuhi syarat.',
        userPoin: 65,
        userProjectCount: 1,
        userTicketsAnswered: 0,
      );
      final decodedReq = FirestoreCodec.decodeRoleRequest(
        'req1',
        FirestoreCodec.encodeRoleRequest(request),
      );
      expect(decodedReq.requestedRole, UserRole.mentor);
      expect(decodedReq.status, RoleRequestStatus.approved);
      expect(decodedReq.userPoin, 65);

      final report = ReplyReportModel(
        id: 'rep1',
        ticketId: 't1',
        replyId: 'r1',
        ticketTitle: 'Judul Tiket',
        reporterId: 'u4',
        reporterName: 'Siti',
        authorId: 'u3',
        authorName: 'Arif',
        replyContent: 'Isi balasan',
        reason: 'Kurang sopan',
        createdAt: time,
        status: ReplyReportStatus.removed,
        feedback: 'Harap gunakan bahasa santun.',
        reviewerId: 'u1',
        reviewerName: 'Budi Santoso',
        reviewedAt: reviewedAt,
      );
      final decodedReport = FirestoreCodec.decodeReplyReport(
        'rep1',
        FirestoreCodec.encodeReplyReport(report),
      );
      expect(decodedReport.status, ReplyReportStatus.removed);
      expect(decodedReport.reviewedAt?.toUtc(), reviewedAt);

      final revocation = RoleRevocationModel(
        id: 'rev1',
        userId: 'u3',
        reviewerId: 'u1',
        reviewerName: 'Budi Santoso',
        reason: 'Pelanggaran berulang',
        revokedRole: UserRole.mentor,
        restoredByRequestId: 'req2',
        createdAt: time,
      );
      final decodedRev = FirestoreCodec.decodeRoleRevocation(
        'rev1',
        FirestoreCodec.encodeRoleRevocation(revocation),
      );
      expect(decodedRev.revokedRole, UserRole.mentor);
      expect(decodedRev.restoredByRequestId, 'req2');
      expect(decodedRev.createdAt.toUtc(), time);
    });

    test('decodes safely with missing fields and unknown enum values', () {
      final user = FirestoreCodec.decodeUser('u_fallback', {
        'activeRole': 'superadmin',
      });
      expect(user.id, 'u_fallback');
      expect(user.activeRole, UserRole.mentee);
      expect(user.isActive, isTrue);
      expect(user.poin, 0);
      expect(user.profilePhoto, isNull);

      final ticket = FirestoreCodec.decodeTicket('t_fallback', {
        'status': 'unknown_status',
      });
      expect(ticket.id, 't_fallback');
      expect(ticket.status, TicketStatus.open);
      expect(ticket.replies, isEmpty);
    });
  });
}
