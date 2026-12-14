import 'package:flutter/material.dart';

import '../scope.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'tabs/customers_tab.dart';
import 'tabs/movies_tab.dart';
import 'tabs/prices_tab.dart';
import 'tabs/reports_tab.dart';
import 'tabs/schedules_tab.dart';
import 'tabs/validate_tab.dart';

enum AdminSection {
  movies(
    'Data Film',
    'Kelola daftar film & status tayang',
    Icons.movie_outlined,
  ),
  schedules(
    'Jadwal Tayang',
    'Atur jam tayang tiap studio',
    Icons.schedule_rounded,
  ),
  prices(
    'Harga Tiket',
    'Atur harga per tipe studio',
    Icons.local_offer_outlined,
  ),
  customers(
    'Data Pelanggan',
    'Kelola akun pelanggan bioskop',
    Icons.groups_outlined,
  ),
  reports(
    'Laporan Penjualan',
    'Pantau transaksi & pendapatan',
    Icons.bar_chart_rounded,
  ),
  validate(
    'Validasi E-Ticket',
    'Scan & validasi tiket masuk',
    Icons.qr_code_scanner_rounded,
  );

  const AdminSection(this.label, this.subtitle, this.icon);

  final String label;
  final String subtitle;
  final IconData icon;
}

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  AdminSection _section = AdminSection.movies;

  void _select(AdminSection section) {
    if (_section == section) {
      _scaffoldKey.currentState?.closeDrawer();
      return;
    }
    setState(() => _section = section);
    _scaffoldKey.currentState?.closeDrawer();
  }

  void _logout() {
    StoreScope.read(context).logout();
  }

  Widget _buildSection() {
    return switch (_section) {
      AdminSection.movies => const MoviesTab(),
      AdminSection.schedules => const SchedulesTab(),
      AdminSection.prices => const PricesTab(),
      AdminSection.customers => const CustomersTab(),
      AdminSection.reports => const ReportsTab(),
      AdminSection.validate => const ValidateTab(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.bg,
      drawer: wide
          ? null
          : Drawer(
              width: 302,
              backgroundColor: AppColors.ink,
              shape: const RoundedRectangleBorder(),
              child: SafeArea(
                child: AdminSidebar(
                  current: _section,
                  onSelect: _select,
                  onLogout: _logout,
                ),
              ),
            ),
      body: Row(
        children: [
          if (wide)
            SizedBox(
              width: 288,
              child: SafeArea(
                right: false,
                child: AdminSidebar(
                  current: _section,
                  onSelect: _select,
                  onLogout: _logout,
                ),
              ),
            ),
          Expanded(
            child: Column(
              children: [
                _TopBar(
                  section: _section,
                  showMenu: !wide,
                  onMenu: () => _scaffoldKey.currentState?.openDrawer(),
                  onLogout: _logout,
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, animation) {
                      final offset = Tween<Offset>(
                        begin: const Offset(0, 0.012),
                        end: Offset.zero,
                      ).animate(animation);
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(position: offset, child: child),
                      );
                    },
                    child: KeyedSubtree(
                      key: ValueKey(_section),
                      child: _buildSection(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AdminSidebar extends StatelessWidget {
  const AdminSidebar({
    super.key,
    required this.current,
    required this.onSelect,
    required this.onLogout,
  });

  final AdminSection current;
  final ValueChanged<AdminSection> onSelect;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.ink,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.brand,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.movie_filter_outlined,
                    color: Colors.white,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 11),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CineGo',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.6,
                          height: 1.2,
                        ),
                      ),
                      Text(
                        'ADMIN PANEL',
                        style: TextStyle(
                          fontSize: 8.5,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w600,
                          color: AppColors.faint,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
          const Padding(
            padding: EdgeInsets.only(left: 6, bottom: 8),
            child: Text(
              'MENU PENGELOLAAN',
              style: TextStyle(
                fontSize: 9,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w700,
                color: Color(0xFF6B7280),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                for (final section in AdminSection.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: _SidebarItem(
                      section: section,
                      selected: current == section,
                      onTap: () => onSelect(section),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white10),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  size: 15,
                  color: AppColors.gold,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Akses Khusus Administrator',
                    style: TextStyle(
                      fontSize: 9.5,
                      color: Color(0xFF94A3B8),
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: onLogout,
            icon: const Icon(Icons.logout_rounded, size: 16),
            label: const Text('Logout Admin'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              minimumSize: const Size(0, 44),
              textStyle: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'CineGo Admin v1.0.0',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 9, color: Color(0xFF52525B)),
          ),
        ],
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.section,
    required this.selected,
    required this.onTap,
  });

  final AdminSection section;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        hoverColor: Colors.white.withValues(alpha: 0.06),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.brand : Colors.transparent,
            borderRadius: BorderRadius.circular(13),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x4D991B1B),
                      blurRadius: 18,
                      offset: Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Icon(
                section.icon,
                size: 18,
                color: selected ? Colors.white : const Color(0xFF9CA3AF),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  section.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.8,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? Colors.white : const Color(0xFFD1D5DB),
                  ),
                ),
              ),
              if (selected)
                Container(
                  width: 5,
                  height: 5,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.section,
    required this.showMenu,
    required this.onMenu,
    required this.onLogout,
  });

  final AdminSection section;
  final bool showMenu;
  final VoidCallback onMenu;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final compact = isCompact(context);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 24),
      height: 68,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          if (showMenu)
            IconButton(
              onPressed: onMenu,
              icon: const Icon(Icons.menu_rounded),
              tooltip: 'Menu',
            )
          else
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: AppColors.line),
              ),
              child: Icon(section.icon, size: 18, color: AppColors.brand),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  section.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 14 : 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                if (!compact)
                  Text(
                    section.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
          ),
          if (!compact) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.successSoft,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFD1FAE5)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.circle, size: 6, color: AppColors.success),
                  SizedBox(width: 5),
                  Text(
                    'Administrator Aktif',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            const SizedBox(
              height: 26,
              child: VerticalDivider(width: 1, color: AppColors.line),
            ),
            const SizedBox(width: 14),
            const _AdminChip(),
            const SizedBox(width: 6),
          ],
          IconButton(
            onPressed: onLogout,
            icon: const Icon(Icons.logout_rounded, size: 18),
            tooltip: 'Logout',
            style: IconButton.styleFrom(
              foregroundColor: AppColors.brand,
              backgroundColor: AppColors.brandSoft.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminChip extends StatelessWidget {
  const _AdminChip();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.ink,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Text(
            'A',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 8),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Admin',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
            Text(
              'Super Admin',
              style: TextStyle(fontSize: 9, color: AppColors.muted),
            ),
          ],
        ),
      ],
    );
  }
}
