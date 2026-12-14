import 'package:flutter/material.dart';

import '../models.dart';
import '../scope.dart';
import '../theme.dart';
import '../widgets/poster.dart';
import '../widgets/ui.dart';
import 'auth_screen.dart';
import 'ticket_detail_screen.dart';

class TicketsScreen extends StatefulWidget {
  const TicketsScreen({super.key, required this.onBrowse});
  final VoidCallback onBrowse;

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  String _filter = 'all'; // all, active, done
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final store = StoreScope.read(context);
      await store.syncAllTickets();
      if (mounted) await store.refreshTickets();
    });
  }

  Future<void> _refresh() async {
    setState(() => _refreshing = true);
    final store = StoreScope.read(context);
    final resent = await store.syncAllTickets();
    final ok = await store.refreshTickets();
    if (!mounted) return;
    setState(() => _refreshing = false);
    showAppSnack(
      context,
      ok
          ? 'Status tiket diperbarui. $resent tiket dikirim ulang ke admin.'
          : 'Server admin tidak terjangkau. Menampilkan data lokal.',
      error: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    if (!store.isAuthenticated) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: AppCard(
            child: EmptyState(
              icon: Icons.confirmation_number_outlined,
              title: 'Login untuk melihat E-Ticket',
              message:
                  'E-Ticket dan riwayat pemesanan Anda akan tampil di sini setelah login.',
              action: FilledButton(
                onPressed: () async {
                  final ok = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(builder: (_) => const AuthScreen()),
                  );
                  if (ok == true && mounted) setState(() {});
                },
                child: const Text('Login / Daftar'),
              ),
            ),
          ),
        ),
      );
    }

    final all = store.myTickets;
    final filtered = all.where((t) {
      if (_filter == 'active') return !t.isValidated;
      if (_filter == 'done') return t.isValidated;
      return true;
    }).toList();

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'E-Ticket Saya',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _refreshing ? null : _refresh,
                      tooltip: 'Perbarui status',
                      icon: _refreshing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(
                              Icons.sync_rounded,
                              color: AppColors.brand,
                            ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                const Text(
                  'Tunjukkan QR code ke petugas untuk validasi masuk studio.',
                  style: TextStyle(fontSize: 11.5, color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'all', label: Text('Semua')),
                    ButtonSegment(
                      value: 'active',
                      label: Text('Belum Dipakai'),
                    ),
                    ButtonSegment(value: 'done', label: Text('Tervalidasi')),
                  ],
                  selected: {_filter},
                  onSelectionChanged: (s) => setState(() => _filter = s.first),
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: filtered.isEmpty
                ? EmptyState(
                    icon: Icons.local_activity_outlined,
                    title: 'Belum ada e-ticket',
                    message: _filter == 'all'
                        ? 'Pesan film favorit Anda dan e-ticket akan muncul di sini.'
                        : 'Tidak ada tiket pada filter ini.',
                    action: _filter == 'all'
                        ? FilledButton(
                            onPressed: widget.onBrowse,
                            child: const Text('Lihat Film'),
                          )
                        : null,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) => _TicketCard(
                      ticket: filtered[i],
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              TicketDetailScreen(ticketCode: filtered[i].code),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.ticket, required this.onTap});
  final Ticket ticket;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AppCard(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Poster(url: ticket.poster, width: 62, height: 90, radius: 10),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          ticket.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      StatusPill(
                        label: ticket.isValidated ? 'Tervalidasi' : 'Aktif',
                        dense: true,
                        foreground: ticket.isValidated
                            ? AppColors.success
                            : const Color(0xFFB45309),
                        background: ticket.isValidated
                            ? AppColors.successSoft
                            : AppColors.goldSoft,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    ticket.datetime,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Kursi: ${ticket.seatLabel}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.brand,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    ticket.code,
                    style: const TextStyle(
                      fontSize: 10,
                      fontFamily: 'monospace',
                      color: AppColors.faint,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.qr_code_2_rounded, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
