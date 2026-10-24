// lib/providers/ticket_provider.dart
// Provider khusus manajemen tiket & balasan

import '../repositories/repository_notifier.dart';

import '../models/models.dart';
import '../repositories/app_repository.dart';
import '../constants/app_strings.dart';
import '../utils/result.dart';
import '../utils/record_id.dart';
import '../utils/validators.dart';
import 'auth_provider.dart';

class TicketProvider extends RepositoryNotifier {
  final AppRepository _repo;
  final AuthProvider _authProvider;

  TicketProvider(this._repo, this._authProvider) : super(_repo);

  // ────────────── Poin Config ──────────────
  static const int poinCreateTicket = 5;
  static const int poinReplyTicket = 10;
  static const int poinAcceptedReply = 25;

  // ────────────── Queries ──────────────
  List<TicketModel> get allTickets => _repo.getAllTickets();
  TicketModel? getTicketById(String ticketId) => _repo.getTicketById(ticketId);

  List<ReplyReportModel> get visibleReports {
    final user = _authProvider.currentUser;
    if (user == null) return [];
    return _repo
        .getAllReplyReports()
        .where((r) => user.role == 'Guru' || r.reporterId == user.id)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  List<ReplyReportModel> get pendingReports => _authProvider.canManageStudents
      ? visibleReports
            .where((r) => r.status == ReplyReportStatus.pending)
            .toList()
      : [];

  ReplyReportModel? getMyReport(String ticketId, String replyId) =>
      visibleReports
          .where(
            (r) =>
                r.reporterId == _authProvider.currentUser?.id &&
                r.ticketId == ticketId &&
                r.replyId == replyId,
          )
          .firstOrNull;

  bool canReportReply(String ticketId, String replyId) {
    final user = _authProvider.currentUser;
    final reply = _repo
        .getTicketById(ticketId)
        ?.replies
        .where((r) => r.id == replyId)
        .firstOrNull;
    return user?.role == 'Siswa' &&
        user?.activeRole == UserRole.mentee &&
        reply != null &&
        reply.authorId != user!.id &&
        _repo.getUserById(reply.authorId)?.role == 'Siswa' &&
        (reply.authorRole == UserRole.mentor ||
            reply.authorRole == UserRole.moderator) &&
        getMyReport(ticketId, replyId) == null;
  }

  List<TicketModel> get openTickets => _repo
      .getAllTickets()
      .where((t) => t.status == TicketStatus.open)
      .toList();

  List<TicketModel> get pendingTickets => _repo
      .getAllTickets()
      .where((t) => t.status != TicketStatus.solved)
      .toList();

  // ────────────── Actions ──────────────

  Result<TicketModel> addTicket(TicketModel ticket) {
    final user = _authProvider.currentUser;
    if (user == null || ticket.authorId != user.id) {
      return const Failure('Silakan masuk dengan akun pemilik tiket.');
    }
    final error =
        Validators.validateRequired(ticket.title, 'Judul tiket') ??
        Validators.validateRequired(ticket.description, 'Deskripsi masalah');
    if (error != null) return Failure(error, code: 'INVALID_INPUT');
    if (ticket.id.trim().isEmpty || _repo.getTicketById(ticket.id) != null) {
      return const Failure('ID tiket kosong atau sudah digunakan.');
    }
    if (ticket.attachment != null &&
        (ticket.attachment!.bytes.isEmpty ||
            ticket.attachment!.bytes.length > 5 * 1024 * 1024)) {
      return const Failure(
        'Lampiran harus berupa gambar dengan ukuran maksimal 5 MB.',
        code: 'INVALID_ATTACHMENT',
      );
    }
    _repo.addTicket(ticket);

    _authProvider.addPoin(poinCreateTicket);
    _authProvider.incrementTicketsCreated();
    _authProvider.addActivity(
      ActivityItem(
        title: AppStrings.activityCreateTicket,
        description: ticket.title,
        time: DateTime.now(),
        icon: 'ticket',
      ),
    );

    notifyListeners();
    return Success(ticket);
  }

  Result<ReplyModel> addReply(String ticketId, ReplyModel reply) {
    final user = _authProvider.currentUser;
    if (user == null ||
        !_authProvider.canReplyToTicket() ||
        reply.authorId != user.id) {
      return const Failure('Akunmu tidak dapat mengirim balasan ini.');
    }
    final error = Validators.validateRequired(reply.content, 'Balasan');
    if (error != null) return Failure(error, code: 'INVALID_INPUT');
    final ticket = _repo.getTicketById(ticketId);
    if (ticket == null) {
      return const Failure('Tiket tidak ditemukan.', code: 'TICKET_NOT_FOUND');
    }
    if (ticket.status == TicketStatus.solved ||
        ticket.replies.any((r) => r.id == reply.id)) {
      return const Failure('Tiket sudah selesai atau balasan sudah dikirim.');
    }
    final firstReply = !ticket.replies.any((r) => r.authorId == user.id);
    ticket.replies.add(reply);

    if (ticket.status == TicketStatus.open) {
      ticket.status = TicketStatus.inProgress;
    }

    if (firstReply && ticket.authorId != user.id) {
      _authProvider.addPoin(poinReplyTicket);
      _authProvider.incrementTicketsAnswered();
    }
    _authProvider.addActivity(
      ActivityItem(
        title: AppStrings.activityReplyTicket,
        description: ticket.title,
        time: DateTime.now(),
        icon: 'reply',
      ),
    );

    notifyListeners();
    return Success(reply);
  }

  Result<ReplyModel> markSolved(String ticketId, String replyId) {
    final user = _authProvider.currentUser;
    final ticket = _repo.getTicketById(ticketId);
    if (user == null ||
        ticket == null ||
        ticket.authorId != user.id ||
        ticket.status == TicketStatus.solved) {
      return const Failure(
        'Hanya pemilik tiket aktif yang dapat memilih jawaban.',
      );
    }
    final reply = ticket.replies.where((r) => r.id == replyId).firstOrNull;
    if (reply == null ||
        reply.isAccepted ||
        reply.authorId == ticket.authorId) {
      return const Failure('Pilih balasan orang lain yang belum diterima.');
    }
    ticket.status = TicketStatus.solved;
    reply.isAccepted = true;
    _authProvider.addPoinToUser(reply.authorId, poinAcceptedReply);

    notifyListeners();
    return Success(reply);
  }

  // ────────────── Moderator Actions ──────────────

  Result<TicketModel> forceMarkSolved(String ticketId) {
    if (!_authProvider.canModerateTicket()) {
      return const Failure(
        'Hanya guru atau moderator aktif yang dapat menutup tiket.',
      );
    }
    final ticket = _repo.getTicketById(ticketId);
    if (ticket == null) {
      return const Failure('Tiket tidak ditemukan.', code: 'TICKET_NOT_FOUND');
    }
    ticket.status = TicketStatus.solved;
    notifyListeners();
    return Success(ticket);
  }

  Result<TicketModel> deleteReply(String ticketId, String replyId) {
    if (!_authProvider.canModerateTicket()) {
      return const Failure(
        'Hanya guru atau moderator aktif yang dapat menghapus balasan.',
      );
    }
    final ticket = _repo.getTicketById(ticketId);
    if (ticket == null) {
      return const Failure('Tiket tidak ditemukan.', code: 'TICKET_NOT_FOUND');
    }
    if (!ticket.replies.any((reply) => reply.id == replyId)) {
      return const Failure('Balasan tidak ditemukan.', code: 'REPLY_NOT_FOUND');
    }
    _removeReply(ticket, replyId);
    notifyListeners();
    return Success(ticket);
  }

  void _removeReply(TicketModel ticket, String replyId) {
    final accepted = ticket.replies.any((r) => r.id == replyId && r.isAccepted);
    ticket.replies.removeWhere((r) => r.id == replyId);
    if (accepted) {
      ticket.status = ticket.replies.isEmpty
          ? TicketStatus.open
          : TicketStatus.inProgress;
    }
  }

  Result<ReplyReportModel> reportReply(
    String ticketId,
    String replyId,
    String reason,
  ) {
    if (!canReportReply(ticketId, replyId)) {
      return const Failure(
        'Hanya Mentee yang dapat melaporkan balasan siswa lain. Balasan harus tersedia dan belum pernah kamu laporkan.',
      );
    }
    final error = Validators.validateRequired(reason, 'Alasan laporan');
    if (error != null) return Failure(error, code: 'INVALID_INPUT');
    final ticket = _repo.getTicketById(ticketId)!;
    final reply = ticket.replies.firstWhere((r) => r.id == replyId);
    final user = _authProvider.currentUser!;
    final report = ReplyReportModel(
      id: newRecordId('report', _repo.getAllReplyReports().map((r) => r.id)),
      ticketId: ticket.id,
      replyId: reply.id,
      ticketTitle: ticket.title,
      reporterId: user.id,
      reporterName: user.name,
      authorId: reply.authorId,
      authorName: reply.authorName,
      replyContent: reply.content,
      reason: reason.trim(),
      createdAt: DateTime.now(),
    );
    _repo.addReplyReport(report);
    notifyListeners();
    return Success(report);
  }

  Result<ReplyReportModel> reviewReport(
    String reportId, {
    required bool removeReply,
    required String feedback,
  }) {
    if (!_authProvider.canManageStudents) {
      return const Failure('Hanya guru aktif yang dapat meninjau laporan.');
    }
    final report = _repo
        .getAllReplyReports()
        .where((r) => r.id == reportId)
        .firstOrNull;
    if (report == null || report.status != ReplyReportStatus.pending) {
      return const Failure('Laporan tidak ditemukan atau sudah ditinjau.');
    }
    final error = Validators.validateRequired(feedback, 'Catatan guru');
    if (error != null) return Failure(error, code: 'INVALID_INPUT');
    final ticket = _repo.getTicketById(report.ticketId);
    if (ticket == null) return const Failure('Tiket tidak ditemukan.');
    final teacher = _authProvider.currentUser!;
    final now = DateTime.now();
    final targets = removeReply
        ? _repo.getAllReplyReports().where(
            (r) =>
                r.ticketId == report.ticketId &&
                r.replyId == report.replyId &&
                r.status == ReplyReportStatus.pending,
          )
        : [report];
    for (final target in targets) {
      target.status = removeReply
          ? ReplyReportStatus.removed
          : ReplyReportStatus.dismissed;
      target.feedback = feedback.trim();
      target.reviewerId = teacher.id;
      target.reviewerName = teacher.name;
      target.reviewedAt = now;
    }
    if (removeReply) {
      _removeReply(ticket, report.replyId);
      _repo
          .getUserById(report.authorId)
          ?.activities
          .insert(
            0,
            ActivityItem(
              title: 'Teguran Balasan',
              description:
                  'Catatan guru ${teacher.name}: ${feedback.trim()}\nTiket: ${report.ticketTitle}',
              time: now,
              icon: 'warning',
            ),
          );
      _authProvider.notifyListeners();
    }
    notifyListeners();
    return Success(report);
  }

  Result<TicketModel> updateTicketTitle(String ticketId, String newTitle) {
    if (!_authProvider.canModerateTicket()) {
      return const Failure(
        'Hanya guru atau moderator aktif yang dapat mengubah judul tiket.',
      );
    }
    final ticket = _repo.getTicketById(ticketId);
    if (ticket == null) {
      return const Failure('Tiket tidak ditemukan.', code: 'TICKET_NOT_FOUND');
    }
    final error = Validators.validateRequired(newTitle, 'Judul tiket');
    if (error != null) return Failure(error, code: 'INVALID_INPUT');
    ticket.title = newTitle.trim();
    notifyListeners();
    return Success(ticket);
  }
}
