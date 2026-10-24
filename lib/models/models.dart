import 'local_image.dart';

// lib/models/models.dart
// Semua model data untuk DevGuild

enum UserRole { mentee, mentor, moderator }

enum TicketStatus { open, inProgress, solved }

enum RoleRequestStatus { pending, approved, rejected }

enum ReplyReportStatus { pending, dismissed, removed }

class UserModel {
  final String id;
  final String nis;
  String password;
  bool isActive;
  final String name;
  final String kelas;
  final String role; // 'Siswa' or 'Guru'
  LocalImage? profilePhoto;
  UserRole activeRole;
  int poin;
  int ticketsCreated;
  int ticketsAnswered;
  final List<String> badges;
  final List<ActivityItem> activities;
  final Set<String> likedProjects;

  UserModel({
    required this.id,
    required this.nis,
    this.password = '', // stored as SHA-256 hash, empty for Guru
    required this.name,
    required this.kelas,
    required this.role,
    this.profilePhoto,
    this.isActive = true,
    this.activeRole = UserRole.mentee,
    this.poin = 0,
    this.ticketsCreated = 0,
    this.ticketsAnswered = 0,
    List<String> badges = const [],
    List<ActivityItem>? activities,
    Set<String>? likedProjects,
  }) : badges = List<String>.from(badges),
       activities = activities ?? [],
       likedProjects = likedProjects ?? {};
}

class ActivityItem {
  final String title;
  final String description;
  final DateTime time;
  final String icon;

  ActivityItem({
    required this.title,
    required this.description,
    required this.time,
    required this.icon,
  });
}

class TicketModel {
  final String id;
  final String authorId;
  final String authorName;
  final String authorKelas;
  String title;
  final String description;
  final String errorCode;
  final String category;
  final LocalImage? attachment;
  TicketStatus status;
  final DateTime createdAt;
  final List<ReplyModel> replies;

  TicketModel({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorKelas,
    required this.title,
    required this.description,
    this.errorCode = '',
    this.category = 'Umum',
    this.attachment,
    this.status = TicketStatus.open,
    required this.createdAt,
    List<ReplyModel>? replies,
  }) : replies = replies ?? [];
}

class ReplyModel {
  final String id;
  final String authorId;
  final String authorName;
  final UserRole authorRole;
  final String content;
  final DateTime createdAt;
  bool isAccepted;

  ReplyModel({
    required this.id,
    required this.authorId,
    required this.authorName,
    this.authorRole = UserRole.mentee,
    required this.content,
    required this.createdAt,
    this.isAccepted = false,
  });
}

class ProjectModel {
  final String id;
  final String authorId;
  final String authorName;
  final String authorKelas;
  String title;
  String description;
  String category;
  String linkAkses;
  String linkGithub;
  List<String> teamMembers;
  List<String> teknologi;
  LocalImage? screenshot;
  bool isValidated;
  bool isRejected;
  String guruFeedback;
  final DateTime createdAt;
  int likes;

  ProjectModel({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorKelas,
    required this.title,
    required this.description,
    this.category = 'Web',
    this.linkAkses = '',
    this.linkGithub = '',
    this.teamMembers = const [],
    this.teknologi = const [],
    this.screenshot,
    this.isValidated = false,
    this.isRejected = false,
    this.guruFeedback = '',
    required this.createdAt,
    this.likes = 0,
  });
}

class RoleRequestModel {
  final String id;
  final String userId;
  final String userName;
  final String userKelas;
  final UserRole requestedRole;
  final DateTime createdAt;
  RoleRequestStatus status;
  String feedback;
  final int userPoin;
  final int userProjectCount;
  final int userTicketsAnswered;

  RoleRequestModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userKelas,
    required this.requestedRole,
    required this.createdAt,
    this.status = RoleRequestStatus.pending,
    this.feedback = '',
    this.userPoin = 0,
    this.userProjectCount = 0,
    this.userTicketsAnswered = 0,
  });
}

/// Keep the original reply available for teacher review even after moderation.
class ReplyReportModel {
  final String id, ticketId, replyId, ticketTitle;
  final String reporterId, reporterName, authorId, authorName, replyContent;
  final String reason;
  final DateTime createdAt;
  ReplyReportStatus status;
  String feedback, reviewerId, reviewerName;
  DateTime? reviewedAt;

  ReplyReportModel({
    required this.id,
    required this.ticketId,
    required this.replyId,
    required this.ticketTitle,
    required this.reporterId,
    required this.reporterName,
    required this.authorId,
    required this.authorName,
    required this.replyContent,
    required this.reason,
    required this.createdAt,
    this.status = ReplyReportStatus.pending,
    this.feedback = '',
    this.reviewerId = '',
    this.reviewerName = '',
    this.reviewedAt,
  });
}

class RoleRevocationModel {
  final String id, userId, reviewerId, reviewerName, reason;
  final UserRole revokedRole;
  final DateTime createdAt;
  String? restoredByRequestId;

  RoleRevocationModel({
    required this.id,
    required this.userId,
    required this.reviewerId,
    required this.reviewerName,
    required this.reason,
    required this.revokedRole,
    required this.createdAt,
    this.restoredByRequestId,
  });
}
