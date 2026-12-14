import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'src/scope.dart';
import 'src/screens/customer_shell.dart';
import 'src/store.dart';
import 'src/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await CustomerStore.load();
  runApp(CineGoCustomerApp(store: store));
}

class CineGoCustomerApp extends StatelessWidget {
  const CineGoCustomerApp({super.key, required this.store});

  final CustomerStore store;

  @override
  Widget build(BuildContext context) {
    return StoreScope(
      store: store,
      child: MaterialApp(
        title: 'CineGo',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        scrollBehavior: const _AppScrollBehavior(),
        home: const CustomerShell(),
      ),
    );
  }
}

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
