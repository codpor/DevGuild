import 'package:devguild/models/models.dart';
import 'package:devguild/providers/auth_provider.dart';
import 'package:devguild/providers/project_provider.dart';
import 'package:devguild/providers/role_provider.dart';
import 'package:devguild/repositories/mock_repository.dart';
import 'package:devguild/screens/siswa/profile_tab.dart';
import 'package:devguild/screens/guru/guru_manajemen.dart';
import 'package:devguild/utils/result.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  late MockRepository repo;
  late AuthProvider auth;
  late ProjectProvider projects;
  late RoleProvider roles;
  late UserModel student;

  setUp(() {
    repo = MockRepository();
    auth = AuthProvider(repo);
    projects = ProjectProvider(repo, auth);
    roles = RoleProvider(repo, auth);
    student = (auth.register(
      nis: '26102402',
      name: 'Mentee Baru',
      kelas: 'X PPLG 1',
      password: 'QaMentor2026',
    ) as Success<UserModel>).data;
  });

  tearDown(() {
    roles.dispose();
    projects.dispose();
    auth.dispose();
  });

  ProjectModel submitWork() {
    final project = ProjectModel(
      id: 'first-work',
      authorId: student.id,
      authorName: student.name,
      authorKelas: student.kelas,
      title: 'Karya Pertama',
      description: 'Portofolio siswa baru',
      createdAt: DateTime.now(),
    );
    expect(projects.addProject(project), isA<Success<ProjectModel>>());
    return project;
  }

  void approveWork() {
    final project = submitWork();
    auth.login('9999', 'admin123');
    expect(
      projects.validateProject(project.id, true),
      isA<Success<ProjectModel>>(),
    );
    auth.login(student.nis, 'QaMentor2026');
  }

  RoleRequestModel apply() {
    return (roles.submitRoleRequest(
      UserRole.mentor,
    ) as Success<RoleRequestModel>).data;
  }

  test(
    'new mentee qualifies through a validated work without replying first',
    () {
      expect(student.activeRole, UserRole.mentee);
      expect(auth.canReplyToTicket(), isFalse);
      expect(roles.canBecomeMentor(student), isFalse);
      approveWork();
      expect(student.poin, 50);
      expect(student.ticketsAnswered, 0);
      expect(roles.canBecomeMentor(student), isTrue);

      final request = apply();
      expect(request.userTicketsAnswered, 0);
      expect(request.status, RoleRequestStatus.pending);
      expect(student.activeRole, UserRole.mentee);
      expect(auth.canReplyToTicket(), isFalse);
      expect(
        roles.approveRoleRequest(request.id),
        isA<Failure<RoleRequestModel>>(),
      );
      expect(
        roles.submitRoleRequest(UserRole.mentor),
        isA<Failure<RoleRequestModel>>(),
      );

      auth.login('9999', 'admin123');
      expect(
        roles.approveRoleRequest(request.id),
        isA<Success<RoleRequestModel>>(),
      );
      auth.login(student.nis, 'QaMentor2026');
      expect(student.activeRole, UserRole.mentor);
      expect(auth.canReplyToTicket(), isTrue);
      expect(auth.canModerateTicket(), isFalse);
    },
  );

  test('points alone cannot qualify a student with an unvalidated work', () {
    submitWork();
    student.poin = RoleProvider.mentorMinPoin;
    expect(roles.canBecomeMentor(student), isFalse);
    expect(
      roles.submitRoleRequest(UserRole.mentor),
      isA<Failure<RoleRequestModel>>(),
    );
    expect(roles.allRoleRequests, isEmpty);
  });

  test('a validated work does not bypass the minimum points', () {
    approveWork();
    student.poin = RoleProvider.mentorMinPoin - 1;
    expect(roles.canBecomeMentor(student), isFalse);
    expect(
      roles.submitRoleRequest(UserRole.mentor),
      isA<Failure<RoleRequestModel>>(),
    );
  });

  for (final changed in ['points', 'work']) {
    test('approval rechecks $changed after the request was submitted', () {
      approveWork();
      final request = apply();
      if (changed == 'points') {
        student.poin = RoleProvider.mentorMinPoin - 1;
      } else {
        repo.getProjectById('first-work')!.isValidated = false;
      }
      auth.login('9999', 'admin123');
      expect(
        roles.approveRoleRequest(request.id),
        isA<Failure<RoleRequestModel>>(),
      );
      expect(request.status, RoleRequestStatus.pending);
      expect(student.activeRole, UserRole.mentee);
    });
  }

  test('rejection keeps mentee permissions and allows a fresh application', () {
    approveWork();
    final first = apply();
    auth.login('9999', 'admin123');
    expect(
      roles.rejectRoleRequest(first.id, 'Tinjau kembali penjelasan karya'),
      isA<Success<RoleRequestModel>>(),
    );
    auth.login(student.nis, 'QaMentor2026');
    expect(auth.canReplyToTicket(), isFalse);
    expect(student.activeRole, UserRole.mentee);
    expect(roles.hasPendingRoleRequest(student.id), isFalse);
    final second = apply();
    expect(second.id, isNot(first.id));
    expect(first.status, RoleRequestStatus.rejected);
    expect(second.status, RoleRequestStatus.pending);
  });

  test(
    'mentor qualification does not remove moderator experience requirements',
    () {
      approveWork();
      expect(roles.canBecomeMentor(student), isTrue);
      expect(roles.canBecomeModerator(student), isFalse);
      expect(roles.getModeratorRequirements(student).length, 3);
      expect(
        roles.submitRoleRequest(UserRole.moderator),
        isA<Failure<RoleRequestModel>>(),
      );
    },
  );

  test('latest decision is selected by date and scoped to the applicant', () {
    final recent = RoleRequestModel(
      id: 'recent',
      userId: student.id,
      userName: student.name,
      userKelas: student.kelas,
      requestedRole: UserRole.mentor,
      createdAt: DateTime(2026, 10, 24),
    );
    repo.addRoleRequest(recent);
    repo.addRoleRequest(
      RoleRequestModel(
        id: 'old',
        userId: student.id,
        userName: student.name,
        userKelas: student.kelas,
        requestedRole: UserRole.mentor,
        createdAt: DateTime(2026, 10, 23),
      ),
    );
    repo.addRoleRequest(
      RoleRequestModel(
        id: 'other-user',
        userId: 'u3',
        userName: 'Orang lain',
        userKelas: 'XII PPLG 1',
        requestedRole: UserRole.moderator,
        createdAt: DateTime(2026, 10, 25),
      ),
    );
    expect(roles.getLatestRequest(student.id), same(recent));
    expect(roles.getLatestRequest('missing'), isNull);
  });

  testWidgets(
    'student sees rejection feedback until a fresh request is pending',
    (tester) async {
      approveWork();
      final request = apply();
      auth.login('9999', 'admin123');
      roles.rejectRoleRequest(request.id, 'Jelaskan kontribusi pada karya');
      auth.login(student.nis, 'QaMentor2026');
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: auth),
            ChangeNotifierProvider.value(value: roles),
          ],
          child: const MaterialApp(home: ProfileTab()),
        ),
      );
      expect(
        find.textContaining('Catatan guru: Jelaskan kontribusi pada karya'),
        findsOneWidget,
      );
      apply();
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Catatan guru: Jelaskan kontribusi pada karya'),
        findsNothing,
      );
      expect(
        find.textContaining('sedang menunggu persetujuan guru'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('teacher role history displays the rejection reason', (
    tester,
  ) async {
    approveWork();
    final request = apply();
    auth.login('9999', 'admin123');
    roles.rejectRoleRequest(request.id, 'Jelaskan kontribusi pada karya');
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider.value(value: roles),
        ],
        child: const MaterialApp(home: GuruManajemen()),
      ),
    );
    await tester.tap(find.text('Permohonan Role'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Catatan guru: Jelaskan kontribusi pada karya'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'eligible first-time mentee can apply from a small-screen profile',
    (tester) async {
      approveWork();
      await tester.binding.setSurfaceSize(const Size(320, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: auth),
            ChangeNotifierProvider.value(value: roles),
          ],
          child: const MaterialApp(home: ProfileTab()),
        ),
      );
      await tester.ensureVisible(find.text('Mentor'));
      await tester.tap(find.text('Mentor'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Minimal 3 tiket dijawab'), findsNothing);
      expect(find.text('Ajukan Permohonan Mentor'), findsOneWidget);
      await tester.ensureVisible(find.text('Ajukan Permohonan Mentor'));
      await tester.tap(find.text('Ajukan Permohonan Mentor'));
      await tester.pumpAndSettle();
      expect(roles.getPendingRequest(student.id), isNotNull);
      expect(student.activeRole, UserRole.mentee);
      expect(auth.canReplyToTicket(), isFalse);
      expect(tester.takeException(), isNull);
    },
  );
}
