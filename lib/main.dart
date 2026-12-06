import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'controller/pillbox_controller.dart';
import 'data/history_repository.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/history_screen.dart';
import 'screens/settings_screen.dart';
import 'theme/pillbox_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://ypoattvnfmxszrdocqxg.supabase.co',
    publishableKey: 'sb_publishable_81bb-oxRBpT2ISJAHLskuw_lv6J6QlJ',
  );
  runApp(const PillBoxApp());
}

class PillBoxApp extends StatelessWidget {
  const PillBoxApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: "Pill o'Clock",
        debugShowCheckedModeBanner: false,
        theme: PillBoxTheme.light(),
        home: const AuthGate(),
      );
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final client = Supabase.instance.client;
    return StreamBuilder<AuthState>(
      stream: client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (snapshot.data?.event == AuthChangeEvent.passwordRecovery) {
          return const PasswordRecoveryScreen();
        }
        final session = snapshot.data?.session ?? client.auth.currentSession;
        if (session == null) return const AuthScreen();
        return AuthenticatedApp(
          key: ValueKey(session.user.id),
          userId: session.user.id,
        );
      },
    );
  }
}

class AuthenticatedApp extends StatefulWidget {
  const AuthenticatedApp({super.key, required this.userId});
  final String userId;

  @override
  State<AuthenticatedApp> createState() => _AuthenticatedAppState();
}

class _AuthenticatedAppState extends State<AuthenticatedApp> {
  late final controller = PillboxController(
    SupabaseHistoryRepository(
      Supabase.instance.client,
      LocalHistoryRepository(widget.userId),
    ),
  );
  late final Future<void> ready = controller.init();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
        future: ready,
        builder: (context, snapshot) => snapshot.connectionState !=
                ConnectionState.done
            ? const Scaffold(body: Center(child: CircularProgressIndicator()))
            : AppShell(controller: controller),
      );
}

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.controller});
  final PillboxController controller;
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
    if (widget.controller.ip.isEmpty) _index = 3;
    WidgetsBinding.instance.addPostFrameCallback((_) => _changed());
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    final msg = widget.controller.takeNotice();
    if (msg != null && mounted)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted)
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(msg)));
      });
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(index: _index, children: [
          HomeScreen(controller: widget.controller),
          DashboardScreen(controller: widget.controller),
          HistoryScreen(controller: widget.controller),
          SettingsScreen(
              controller: widget.controller,
              firstLaunch: widget.controller.ip.isEmpty)
        ]),
        bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.medication_outlined),
                  selectedIcon: Icon(Icons.medication),
                  label: 'Home'),
              NavigationDestination(
                  icon: Icon(Icons.insights_outlined),
                  selectedIcon: Icon(Icons.insights),
                  label: 'Dashboard'),
              NavigationDestination(
                  icon: Icon(Icons.history), label: 'History'),
              NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings),
                  label: 'Settings'),
            ]),
      );
}
