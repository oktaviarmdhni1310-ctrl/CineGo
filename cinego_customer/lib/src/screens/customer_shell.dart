import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../scope.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'tickets_screen.dart';

class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key});

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell>
    with WidgetsBindingObserver {
  int _index = 0;
  Timer? _syncTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final store = StoreScope.read(context);
      store.initializeConnection();
      store.refreshTickets();
    });
    // Keep the ticket status fresh app-wide, not only while the detail page is
    // open. Once the admin validates a QR, the customer app follows shortly.
    _syncTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted) return;
      // Movie changes from the admin must also reach guests who are only
      // browsing the catalog, so this poll is not limited to logged-in users.
      StoreScope.read(context).refreshTickets();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _syncTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted) return;
    final store = StoreScope.read(context);
    store.ensureConnection();
    store.refreshTickets();
  }

  void _goTo(int index) {
    setState(() => _index = index);
    final store = StoreScope.read(context);
    store.refreshTickets();
    // Returning to Beranda should show a movie the admin has just added
    // without waiting for the next poll.
    if (index == 0) store.refreshMovies(force: true);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final tabs = [
      HomeScreen(onOpenTickets: () => _goTo(1), onOpenProfile: () => _goTo(2)),
      TicketsScreen(onBrowse: () => _goTo(0)),
      ProfileScreen(onBrowse: () => _goTo(0)),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        body: IndexedStack(index: _index, children: tabs),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _goTo,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible:
                    store.isAuthenticated &&
                    store.myTickets.any((t) => !t.isValidated),
                label: Text(
                  '${store.myTickets.where((t) => !t.isValidated).length}',
                  style: const TextStyle(fontSize: 9),
                ),
                child: const Icon(Icons.confirmation_number_outlined),
              ),
              selectedIcon: const Icon(Icons.confirmation_number_rounded),
              label: 'E-Ticket',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Akun',
            ),
          ],
        ),
      ),
    );
  }
}
