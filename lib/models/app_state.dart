import 'models.dart';

/// Semua data domain yang harus disimpan bersama dalam satu transaksi.
class AppState {
  final List<UserModel> users;
  final List<TicketModel> tickets;
  final List<ProjectModel> projects;
  final List<RoleRequestModel> roleRequests;
  final List<ReplyReportModel> replyReports;
  final List<RoleRevocationModel> roleRevocations;

  AppState({
    required List<UserModel> users,
    required List<TicketModel> tickets,
    required List<ProjectModel> projects,
    List<RoleRequestModel> roleRequests = const [],
    List<ReplyReportModel> replyReports = const [],
    List<RoleRevocationModel> roleRevocations = const [],
  }) : users = List.of(users),
       tickets = List.of(tickets),
       projects = List.of(projects),
       roleRequests = List.of(roleRequests),
       replyReports = List.of(replyReports),
       roleRevocations = List.of(roleRevocations);
}
