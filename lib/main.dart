import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'constants/app_strings.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/project_provider.dart';
import 'providers/role_provider.dart';
import 'providers/ticket_provider.dart';
import 'repositories/app_repository.dart';
import 'repositories/firebase_repository.dart';
import 'repositories/local_repository.dart';
import 'router/app_router.dart';
import 'screens/splash_screen.dart';
import 'theme.dart';
import 'widgets/storage_banner.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DevGuildBootstrap());
}

Future<AppRepository> _openDefaultRepository() async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    return await FirebaseRepository.open();
  } on UnsupportedError {
    // Platform belum dikonfigurasi di DefaultFirebaseOptions (mis. Web/Desktop):
    // gunakan penyimpanan lokal Sembast sebagai fallback.
    return LocalRepository.open();
  }
}

class DevGuildBootstrap extends StatefulWidget {
  final Future<AppRepository> Function()? openRepository;
  const DevGuildBootstrap({super.key, this.openRepository});

  @override
  State<DevGuildBootstrap> createState() => _DevGuildBootstrapState();
}

class _DevGuildBootstrapState extends State<DevGuildBootstrap> {
  late Future<AppRepository> _opening;

  @override
  void initState() {
    super.initState();
    _open();
  }

  void _open() {
    _opening = (widget.openRepository ?? _openDefaultRepository)();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<AppRepository>(
    future: _opening,
    builder: (context, snapshot) {
      if (snapshot.hasData) {
        return _AppSession(repository: snapshot.requireData);
      }
      return MaterialApp(
        title: AppStrings.appName,
        theme: AppTheme.lightTheme,
        debugShowCheckedModeBanner: false,
        home: SplashScreen(
          onRetry: snapshot.hasError ? () => setState(_open) : null,
        ),
      );
    },
  );
}

class _AppSession extends StatefulWidget {
  final AppRepository repository;
  const _AppSession({required this.repository});
  @override
  State<_AppSession> createState() => _AppSessionState();
}

class _AppSessionState extends State<_AppSession> {
  late final AuthProvider _auth;
  late final TicketProvider _tickets;
  late final ProjectProvider _projects;
  late final RoleProvider _roles;
  late final GoRouter _router;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    final repository = widget.repository;
    _auth = AuthProvider(repository);
    _tickets = TicketProvider(repository, _auth);
    _projects = ProjectProvider(repository, _auth);
    _roles = RoleProvider(repository, _auth);
    _router = AppRouter.createRouter(_auth);
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        if (state != AppLifecycleState.resumed) {
          unawaited(repository.flush().catchError((Object _) {}));
        }
      },
      onExitRequested: () async {
        try {
          await repository.flush();
          return AppExitResponse.exit;
        } catch (_) {
          return AppExitResponse.cancel;
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _router.dispose();
    _roles.dispose();
    _projects.dispose();
    _tickets.dispose();
    _auth.dispose();
    unawaited(widget.repository.close().catchError((Object _) {}));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: _auth),
      ChangeNotifierProvider.value(value: _tickets),
      ChangeNotifierProvider.value(value: _projects),
      ChangeNotifierProvider.value(value: _roles),
    ],
    child: DevGuildApp(router: _router, repository: widget.repository),
  );
}

class DevGuildApp extends StatelessWidget {
  final GoRouter router;
  final AppRepository? repository;
  const DevGuildApp({super.key, required this.router, this.repository});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: AppStrings.appName,
      theme: AppTheme.lightTheme,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      builder: repository == null
          ? null
          : (context, child) =>
                StorageBanner(repository: repository!, child: child!),
    );
  }
}
