import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/local_image.dart';
import '../models/models.dart';

/// Serialisasi dan deserialisasi model DevGuild ke/dari dokumen Cloud Firestore.
class FirestoreCodec {
  FirestoreCodec._();

  static Map<String, dynamic> encodeUser(UserModel u) => {
    'id': u.id,
    'nis': u.nis,
    'password': u.password,
    'name': u.name,
    'kelas': u.kelas,
    'role': u.role,
    'isActive': u.isActive,
    'activeRole': u.activeRole.name,
    'poin': u.poin,
    'ticketsCreated': u.ticketsCreated,
    'ticketsAnswered': u.ticketsAnswered,
    'profilePhoto': _encodeImage(u.profilePhoto),
    'badges': List<String>.from(u.badges),
    'likedProjects': u.likedProjects.toList(),
    'activities': u.activities
        .map(
          (a) => {
            'title': a.title,
            'description': a.description,
            'time': Timestamp.fromDate(a.time),
            'icon': a.icon,
          },
        )
        .toList(),
  };

  static UserModel decodeUser(String docId, Map<String, dynamic> data) =>
      UserModel(
        id: data['id'] as String? ?? docId,
        nis: data['nis'] as String? ?? '',
        password: data['password'] as String? ?? '',
        name: data['name'] as String? ?? '',
        kelas: data['kelas'] as String? ?? '',
        role: data['role'] as String? ?? 'Siswa',
        isActive: data['isActive'] as bool? ?? true,
        activeRole: _enumByName(
          UserRole.values,
          data['activeRole'] as String?,
          UserRole.mentee,
        ),
        poin: (data['poin'] as num?)?.toInt() ?? 0,
        ticketsCreated: (data['ticketsCreated'] as num?)?.toInt() ?? 0,
        ticketsAnswered: (data['ticketsAnswered'] as num?)?.toInt() ?? 0,
        profilePhoto: _decodeImage(data['profilePhoto']),
        badges: List<String>.from(data['badges'] as List? ?? const []),
        likedProjects: Set<String>.from(
          data['likedProjects'] as List? ?? const [],
        ),
        activities: (data['activities'] as List? ?? const [])
            .map((item) => Map<String, dynamic>.from(item as Map))
            .map(
              (a) => ActivityItem(
                title: a['title'] as String? ?? '',
                description: a['description'] as String? ?? '',
                time: _readDateTime(a['time']),
                icon: a['icon'] as String? ?? 'info',
              ),
            )
            .toList(),
      );

  static Map<String, dynamic> encodeTicket(TicketModel t) => {
    'id': t.id,
    'authorId': t.authorId,
    'authorName': t.authorName,
    'authorKelas': t.authorKelas,
    'title': t.title,
    'description': t.description,
    'errorCode': t.errorCode,
    'category': t.category,
    'attachment': _encodeImage(t.attachment),
    'status': t.status.name,
    'createdAt': Timestamp.fromDate(t.createdAt),
    'replies': t.replies
        .map(
          (r) => {
            'id': r.id,
            'authorId': r.authorId,
            'authorName': r.authorName,
            'authorRole': r.authorRole.name,
            'content': r.content,
            'createdAt': Timestamp.fromDate(r.createdAt),
            'isAccepted': r.isAccepted,
          },
        )
        .toList(),
  };

  static TicketModel decodeTicket(String docId, Map<String, dynamic> data) =>
      TicketModel(
        id: data['id'] as String? ?? docId,
        authorId: data['authorId'] as String? ?? '',
        authorName: data['authorName'] as String? ?? '',
        authorKelas: data['authorKelas'] as String? ?? '',
        title: data['title'] as String? ?? '',
        description: data['description'] as String? ?? '',
        errorCode: data['errorCode'] as String? ?? '',
        category: data['category'] as String? ?? 'Umum',
        attachment: _decodeImage(data['attachment']),
        status: _enumByName(
          TicketStatus.values,
          data['status'] as String?,
          TicketStatus.open,
        ),
        createdAt: _readDateTime(data['createdAt']),
        replies: (data['replies'] as List? ?? const [])
            .map((item) => Map<String, dynamic>.from(item as Map))
            .map(
              (r) => ReplyModel(
                id: r['id'] as String? ?? '',
                authorId: r['authorId'] as String? ?? '',
                authorName: r['authorName'] as String? ?? '',
                authorRole: _enumByName(
                  UserRole.values,
                  r['authorRole'] as String?,
                  UserRole.mentee,
                ),
                content: r['content'] as String? ?? '',
                createdAt: _readDateTime(r['createdAt']),
                isAccepted: r['isAccepted'] as bool? ?? false,
              ),
            )
            .toList(),
      );

  static Map<String, dynamic> encodeProject(ProjectModel p) => {
    'id': p.id,
    'authorId': p.authorId,
    'authorName': p.authorName,
    'authorKelas': p.authorKelas,
    'title': p.title,
    'description': p.description,
    'category': p.category,
    'linkAkses': p.linkAkses,
    'linkGithub': p.linkGithub,
    'teamMembers': List<String>.from(p.teamMembers),
    'teknologi': List<String>.from(p.teknologi),
    'screenshot': _encodeImage(p.screenshot),
    'isValidated': p.isValidated,
    'isRejected': p.isRejected,
    'guruFeedback': p.guruFeedback,
    'createdAt': Timestamp.fromDate(p.createdAt),
    'likes': p.likes,
  };

  static ProjectModel decodeProject(String docId, Map<String, dynamic> data) =>
      ProjectModel(
        id: data['id'] as String? ?? docId,
        authorId: data['authorId'] as String? ?? '',
        authorName: data['authorName'] as String? ?? '',
        authorKelas: data['authorKelas'] as String? ?? '',
        title: data['title'] as String? ?? '',
        description: data['description'] as String? ?? '',
        category: data['category'] as String? ?? 'Web',
        linkAkses: data['linkAkses'] as String? ?? '',
        linkGithub: data['linkGithub'] as String? ?? '',
        teamMembers: List<String>.from(
          data['teamMembers'] as List? ?? const [],
        ),
        teknologi: List<String>.from(data['teknologi'] as List? ?? const []),
        screenshot: _decodeImage(data['screenshot']),
        isValidated: data['isValidated'] as bool? ?? false,
        isRejected: data['isRejected'] as bool? ?? false,
        guruFeedback: data['guruFeedback'] as String? ?? '',
        createdAt: _readDateTime(data['createdAt']),
        likes: (data['likes'] as num?)?.toInt() ?? 0,
      );

  static Map<String, dynamic> encodeRoleRequest(RoleRequestModel r) => {
    'id': r.id,
    'userId': r.userId,
    'userName': r.userName,
    'userKelas': r.userKelas,
    'requestedRole': r.requestedRole.name,
    'createdAt': Timestamp.fromDate(r.createdAt),
    'status': r.status.name,
    'feedback': r.feedback,
    'userPoin': r.userPoin,
    'userProjectCount': r.userProjectCount,
    'userTicketsAnswered': r.userTicketsAnswered,
  };

  static RoleRequestModel decodeRoleRequest(
    String docId,
    Map<String, dynamic> data,
  ) => RoleRequestModel(
    id: data['id'] as String? ?? docId,
    userId: data['userId'] as String? ?? '',
    userName: data['userName'] as String? ?? '',
    userKelas: data['userKelas'] as String? ?? '',
    requestedRole: _enumByName(
      UserRole.values,
      data['requestedRole'] as String?,
      UserRole.mentor,
    ),
    createdAt: _readDateTime(data['createdAt']),
    status: _enumByName(
      RoleRequestStatus.values,
      data['status'] as String?,
      RoleRequestStatus.pending,
    ),
    feedback: data['feedback'] as String? ?? '',
    userPoin: (data['userPoin'] as num?)?.toInt() ?? 0,
    userProjectCount: (data['userProjectCount'] as num?)?.toInt() ?? 0,
    userTicketsAnswered: (data['userTicketsAnswered'] as num?)?.toInt() ?? 0,
  );

  static Map<String, dynamic> encodeReplyReport(ReplyReportModel r) => {
    'id': r.id,
    'ticketId': r.ticketId,
    'replyId': r.replyId,
    'ticketTitle': r.ticketTitle,
    'reporterId': r.reporterId,
    'reporterName': r.reporterName,
    'authorId': r.authorId,
    'authorName': r.authorName,
    'replyContent': r.replyContent,
    'reason': r.reason,
    'createdAt': Timestamp.fromDate(r.createdAt),
    'status': r.status.name,
    'feedback': r.feedback,
    'reviewerId': r.reviewerId,
    'reviewerName': r.reviewerName,
    'reviewedAt': r.reviewedAt == null
        ? null
        : Timestamp.fromDate(r.reviewedAt!),
  };

  static ReplyReportModel decodeReplyReport(
    String docId,
    Map<String, dynamic> data,
  ) => ReplyReportModel(
    id: data['id'] as String? ?? docId,
    ticketId: data['ticketId'] as String? ?? '',
    replyId: data['replyId'] as String? ?? '',
    ticketTitle: data['ticketTitle'] as String? ?? '',
    reporterId: data['reporterId'] as String? ?? '',
    reporterName: data['reporterName'] as String? ?? '',
    authorId: data['authorId'] as String? ?? '',
    authorName: data['authorName'] as String? ?? '',
    replyContent: data['replyContent'] as String? ?? '',
    reason: data['reason'] as String? ?? '',
    createdAt: _readDateTime(data['createdAt']),
    status: _enumByName(
      ReplyReportStatus.values,
      data['status'] as String?,
      ReplyReportStatus.pending,
    ),
    feedback: data['feedback'] as String? ?? '',
    reviewerId: data['reviewerId'] as String? ?? '',
    reviewerName: data['reviewerName'] as String? ?? '',
    reviewedAt: data['reviewedAt'] == null
        ? null
        : _readDateTime(data['reviewedAt']),
  );

  static Map<String, dynamic> encodeRoleRevocation(RoleRevocationModel r) => {
    'id': r.id,
    'userId': r.userId,
    'reviewerId': r.reviewerId,
    'reviewerName': r.reviewerName,
    'reason': r.reason,
    'revokedRole': r.revokedRole.name,
    'restoredByRequestId': r.restoredByRequestId,
    'createdAt': Timestamp.fromDate(r.createdAt),
  };

  static RoleRevocationModel decodeRoleRevocation(
    String docId,
    Map<String, dynamic> data,
  ) => RoleRevocationModel(
    id: data['id'] as String? ?? docId,
    userId: data['userId'] as String? ?? '',
    reviewerId: data['reviewerId'] as String? ?? '',
    reviewerName: data['reviewerName'] as String? ?? '',
    reason: data['reason'] as String? ?? '',
    revokedRole: _enumByName(
      UserRole.values,
      data['revokedRole'] as String?,
      UserRole.mentor,
    ),
    restoredByRequestId: data['restoredByRequestId'] as String?,
    createdAt: _readDateTime(data['createdAt']),
  );

  static Map<String, dynamic>? _encodeImage(LocalImage? image) => image == null
      ? null
      : {'name': image.name, 'bytes': Blob(Uint8List.fromList(image.bytes))};

  static LocalImage? _decodeImage(Object? value) {
    if (value == null) return null;
    final map = Map<String, dynamic>.from(value as Map);
    final raw = map['bytes'];
    final Uint8List bytes;
    if (raw is Blob) {
      bytes = raw.bytes;
    } else if (raw is Uint8List) {
      bytes = raw;
    } else if (raw is List) {
      bytes = Uint8List.fromList(raw.cast<int>());
    } else {
      return null;
    }
    return LocalImage(name: map['name'] as String? ?? 'image.png', bytes: bytes);
  }

  static DateTime _readDateTime(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }

  static T _enumByName<T extends Enum>(
    List<T> values,
    String? name,
    T fallback,
  ) {
    if (name == null) return fallback;
    for (final value in values) {
      if (value.name == name) return value;
    }
    return fallback;
  }
}
