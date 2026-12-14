import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'src/scope.dart';
import 'src/screens/admin_shell.dart';
import 'src/screens/login_screen.dart';
import 'src/store.dart';
import 'src/sync_server.dart';
import 'src/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await AppStore.load();
  await CineGoSyncServer.start(store);
  runApp(CineGoApp(store: store));
}

class CineGoApp extends StatelessWidget {
  const CineGoApp({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return StoreScope(
      store: store,
      child: MaterialApp(
        title: 'CineGo Admin',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        scrollBehavior: const _AppScrollBehavior(),
        home: const _RootGate(),
      ),
    );
  }
}

class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: store.isAuthenticated
          ? const SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: Brightness.dark,
              statusBarBrightness: Brightness.light,
              systemNavigationBarColor: AppColors.bg,
              systemNavigationBarIconBrightness: Brightness.dark,
            )
          : const SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: Brightness.light,
              statusBarBrightness: Brightness.dark,
              systemNavigationBarColor: AppColors.ink,
              systemNavigationBarIconBrightness: Brightness.light,
            ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: store.isAuthenticated
            ? const AdminShell(key: ValueKey('admin-shell'))
            : const LoginScreen(key: ValueKey('admin-login')),
      ),
    );
  }
}

/// Allows drag-to-scroll with a mouse/trackpad on Windows.
class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
  };
}
