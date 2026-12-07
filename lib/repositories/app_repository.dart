// lib/repositories/app_repository.dart
// Abstract repository interface — kontrak data layer
// LocalRepository & FirebaseRepository digunakan aplikasi; MockRepository untuk test.

import 'package:flutter/foundation.dart';

import '../models/models.dart';

enum SaveStatus { saved, saving, failed }

abstract class AppRepository {
  /// Dipanggil notifier setelah mutasi domain selesai; mock tetap di memori.
  void markChanged() {}

  /// Status sinkronisasi/penyimpanan untuk ditampilkan oleh StorageBanner.
  ValueListenable<SaveStatus>? get saveStatusListenable => null;
  String get saveErrorMessage =>
      'Perubahan belum tersimpan. Periksa koneksi atau penyimpanan lalu coba lagi.';

  /// Listener untuk pembaruan data dari backend (real-time sync).
  void addRemoteListener(VoidCallback listener) {}
  void removeRemoteListener(VoidCallback listener) {}

  /// Hook autentikasi agar backend (mis. FirebaseAuth) ikut tersinkron.
  Future<void> onUserAuthenticated(String nis, String password) async {}
  Future<void> onUserLoggedOut() async {}

  Future<void> flush() async {}
  Future<void> close() async {}

  // ────────────── Users ──────────────
  List<UserModel> getAllSiswa();
  UserModel? getUserByNis(String nis);
  UserModel? getUserById(String id);
  String generateUserId();
  void addUser(UserModel user);
  bool nisExists(String nis);

  // ────────────── Tickets ──────────────
  List<TicketModel> getAllTickets();
  TicketModel? getTicketById(String ticketId);
  void addTicket(TicketModel ticket);

  // ────────────── Projects ──────────────
  List<ProjectModel> getAllProjects();
  ProjectModel? getProjectById(String projectId);
  void addProject(ProjectModel project);

  // ────────────── Role Requests ──────────────
  List<RoleRequestModel> getAllRoleRequests();
  RoleRequestModel? getRoleRequestById(String requestId);
  void addRoleRequest(RoleRequestModel request);

  List<ReplyReportModel> getAllReplyReports();
  void addReplyReport(ReplyReportModel report);
  List<RoleRevocationModel> getAllRoleRevocations();
  void addRoleRevocation(RoleRevocationModel revocation);

  // ────────────── Leaderboard ──────────────
  List<UserModel> getLeaderboard();

  // ────────────── Computed Queries ──────────────
  int getValidatedProjectCount(String userId);
}
