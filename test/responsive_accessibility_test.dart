import 'dart:ui' show Tristate;

import 'package:devguild/providers/auth_provider.dart';
import 'package:devguild/providers/project_provider.dart';
import 'package:devguild/providers/role_provider.dart';
import 'package:devguild/providers/ticket_provider.dart';
import 'package:devguild/repositories/mock_repository.dart';
import 'package:devguild/screens/login_screen.dart';
import 'package:devguild/screens/siswa/profile_tab.dart';
import 'package:devguild/screens/siswa/leaderboard_tab.dart';
import 'package:devguild/screens/guru/guru_dashboard.dart';
import 'package:devguild/screens/register_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  late MockRepository repo;
  late AuthProvider auth;
  late ProjectProvider projects;
  late TicketProvider tickets;
  late RoleProvider roles;
  setUp(() {
    repo = MockRepository();
    auth = AuthProvider(repo);
    projects = ProjectProvider(repo, auth);
    tickets = TicketProvider(repo, auth);
    roles = RoleProvider(repo, auth);
  });
  tearDown(() {
    roles.dispose();
    tickets.dispose();
    projects.dispose();
    auth.dispose();
  });

  Future<void> show(WidgetTester tester, Widget screen, Size size) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider.value(value: projects),
          ChangeNotifierProvider.value(value: tickets),
          ChangeNotifierProvider.value(value: roles),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(2)),
            child: child!,
          ),
          home: screen,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final size in [const Size(360, 760), const Size(800, 360)]) {
    testWidgets('login supports large text at $size', (tester) async {
      await show(tester, const LoginScreen(), size);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Masuk'));
      expect(tester.takeException(), isNull);
    });
    testWidgets('register supports large text at $size', (tester) async {
      await show(tester, const RegisterScreen(), size);
      expect(tester.takeException(), isNull);
    });
    testWidgets('profile supports large text at $size', (tester) async {
      auth.login('2201', 'password123');
      await show(tester, const ProfileTab(), size);
      expect(tester.takeException(), isNull);
    });
    testWidgets('leaderboard supports large text at $size', (tester) async {
      auth.login('2201', 'password123');
      await show(tester, const LeaderboardTab(), size);
      expect(tester.takeException(), isNull);
    });
    testWidgets('teacher dashboard supports large text at $size', (
      tester,
    ) async {
      auth.login('9999', 'admin123');
      await show(tester, GuruDashboard(onTabSelected: (_) {}), size);
      expect(tester.takeException(), isNull);
    });
    testWidgets('mentor requirements scroll with large text at $size', (
      tester,
    ) async {
      auth.login('2201', 'password123');
      roles.switchToMentee();
      await show(tester, const ProfileTab(), size);
      await tester.scrollUntilVisible(
        find.text('Mentor'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mentor'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Ajukan Permohonan Mentor'));
      await tester.tap(find.text('Ajukan Permohonan Mentor'));
      await tester.pumpAndSettle();
      expect(roles.getPendingRequest(auth.currentUser!.id), isNotNull);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('role controls expose button and selected state', (tester) async {
    final handle = tester.ensureSemantics();
    auth.login('2201', 'password123');
    roles.switchToMentee();
    await show(tester, const ProfileTab(), const Size(420, 900));
    final mentee = tester.getSemantics(
      find.bySemanticsLabel('Mentee, Bertanya'),
    );
    expect(mentee.flagsCollection.isButton, isTrue);
    expect(mentee.flagsCollection.isSelected, Tristate.isTrue);
    final mentor = tester.getSemantics(
      find.bySemanticsLabel('Mentor, Menjawab'),
    );
    expect(mentor.flagsCollection.isButton, isTrue);
    expect(mentor.flagsCollection.isSelected, Tristate.isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Mentee, Bertanya'))
          .flagsCollection
          .isFocused,
      Tristate.isTrue,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Menjadi Moderator'), findsOneWidget);
    handle.dispose();
  });
}
