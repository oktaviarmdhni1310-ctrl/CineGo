import 'package:flutter/material.dart';

import '../../format.dart';
import '../../models.dart';
import '../../scope.dart';
import '../../theme.dart';
import '../../widgets/poster.dart';
import '../../widgets/ui.dart';

class ReportsTab extends StatelessWidget {
  const ReportsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final tickets = store.tickets;
    final compact = isCompact(context);

    return SingleChildScrollView(
      padding: EdgeInsets.all(pageGutter(context)),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PageHeader(
                title: 'Laporan Penjualan',
                subtitle:
                    'Ringkasan pendapatan dan rincian seluruh transaksi tiket bioskop.',
                icon: Icons.bar_chart_rounded,
              ),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 1000
                      ? 4
                      : constraints.maxWidth >= 560
                      ? 2
                      : 1;
                  const gap = 12.0;
                  final width =
                      (constraints.maxWidth - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      SizedBox(
                        width: width,
                        child: _StatCard(
                          label: 'Total Pendapatan',
                          value: rupiah(store.totalRevenue),
                          icon: Icons.account_balance_wallet_outlined,
                          accent: AppColors.success,
                          background: AppColors.successSoft,
                          footnote: 'Dari ${store.totalTransactions} transaksi',
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: _StatCard(
                          label: 'Tiket Terjual',
                          value: '${store.totalSeats}',
                          suffix: 'tiket',
                          icon: Icons.confirmation_number_outlined,
                          accent: AppColors.brand,
                          background: AppColors.brandSoft,
                          footnote:
                              'Rata-rata ${rupiah(store.averageTicketValue)} / transaksi',
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: _StatCard(
                          label: 'Transaksi',
                          value: '${store.totalTransactions}',
                          suffix: 'transaksi',
                          icon: Icons.receipt_long_outlined,
                          accent: const Color(0xFF1D4ED8),
                          background: const Color(0xFFEFF6FF),
                          footnote: 'Tercatat pada sistem',
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: _StatCard(
                          label: 'E-Ticket Tervalidasi',
                          value: '${store.validatedCount}',
                          suffix: 'dari ${store.tickets.length}',
                          icon: Icons.verified_outlined,
                          accent: const Color(0xFFB45309),
                          background: AppColors.goldSoft,
                          footnote: 'Sudah masuk studio',
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: AppColors.brandSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.receipt_long_outlined,
                              size: 17,
                              color: AppColors.brand,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Rincian Transaksi Penjualan Tiket',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'Semua transaksi yang tercatat di sistem CineGo.',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          StatusPill(
                            label: '${tickets.length} transaksi',
                            foreground: AppColors.muted,
                            background: AppColors.surfaceMuted,
                            borderColor: AppColors.line,
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    if (tickets.isEmpty)
                      const EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'Belum ada transaksi',
                        message:
                            'Transaksi penjualan tiket akan muncul di sini setelah pelanggan melakukan pemesanan.',
                      )
                    else if (compact)
                      Column(
                        children: [
                          for (var i = 0; i < tickets.length; i++) ...[
                            _TicketTile(ticket: tickets[i]),
                            if (i != tickets.length - 1)
                              const Divider(height: 1),
                          ],
                        ],
                      )
                    else
                      Column(
                        children: [
                          const _TableHeader(),
                          for (var i = 0; i < tickets.length; i++) ...[
                            _TableRow(ticket: tickets[i]),
                            if (i != tickets.length - 1)
                              const Divider(height: 1),
                          ],
                          _TableFooter(
                            total: tickets.fold(
                              0,
                              (sum, ticket) => sum + ticket.total,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    required this.background,
    this.suffix,
    this.footnote,
  });

  final String label;
  final String value;
  final String? suffix;
  final IconData icon;
  final Color accent;
  final Color background;
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 17, color: accent),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                    color: accent == AppColors.success
                        ? accent
                        : AppColors.text,
                  ),
                ),
                if (suffix != null) ...[
                  const SizedBox(width: 5),
                  Text(
                    suffix!,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (footnote != null) ...[
            const SizedBox(height: 3),
            Text(
              footnote!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 9.5, color: AppColors.faint),
            ),
          ],
        ],
      ),
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
      color: AppColors.surfaceMuted,
      child: const Row(
        children: [
          Expanded(flex: 3, child: _HeaderCell('Kode')),
          Expanded(flex: 4, child: _HeaderCell('Film')),
          Expanded(flex: 3, child: _HeaderCell('Pelanggan')),
          Expanded(flex: 2, child: _HeaderCell('Kursi')),
          Expanded(flex: 3, child: _HeaderCell('Total', alignEnd: true)),
          Expanded(flex: 3, child: _HeaderCell('Status', alignEnd: true)),
        ],
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  const _HeaderCell(this.text, {this.alignEnd = false});

  final String text;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      textAlign: alignEnd ? TextAlign.right : TextAlign.left,
      style: const TextStyle(
        fontSize: 9,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.6,
        color: AppColors.muted,
      ),
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({required this.ticket});

  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              ticket.code,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10,
                fontFamily: 'monospace',
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
                letterSpacing: -0.2,
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Row(
              children: [
                Poster(url: ticket.poster, width: 26, height: 38, radius: 6),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ticket.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              ticket.customerName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                color: AppColors.muted,
                height: 1.4,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              ticket.seatLabel,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: AppColors.brand,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              rupiah(ticket.total),
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppColors.success,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Align(
              alignment: Alignment.centerRight,
              child: _TicketStatus(ticket: ticket),
            ),
          ),
        ],
      ),
    );
  }
}

class _TableFooter extends StatelessWidget {
  const _TableFooter({required this.total});

  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
      decoration: const BoxDecoration(
        color: AppColors.surfaceMuted,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.summarize_outlined,
            size: 14,
            color: AppColors.muted,
          ),
          const SizedBox(width: 7),
          const Text(
            'Total keseluruhan',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
          const Spacer(),
          Text(
            rupiah(total),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.success,
            ),
          ),
        ],
      ),
    );
  }
}

class _TicketTile extends StatelessWidget {
  const _TicketTile({required this.ticket});

  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Poster(url: ticket.poster, width: 34, height: 48, radius: 7),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ticket.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ticket.customerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              _TicketStatus(ticket: ticket),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              StatusPill(
                label: ticket.code,
                dense: true,
                foreground: AppColors.muted,
                background: AppColors.surfaceMuted,
                borderColor: AppColors.line,
              ),
              const SizedBox(width: 6),
              StatusPill(
                label: 'Kursi ${ticket.seatLabel}',
                dense: true,
                foreground: AppColors.brand,
                background: AppColors.brandSoft.withValues(alpha: 0.6),
              ),
              const Spacer(),
              Text(
                rupiah(ticket.total),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TicketStatus extends StatelessWidget {
  const _TicketStatus({required this.ticket});

  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    final validated = ticket.isValidated;
    return StatusPill(
      label: validated ? 'Tervalidasi' : 'Belum masuk',
      dense: true,
      icon: validated
          ? Icons.check_circle_outline_rounded
          : Icons.schedule_rounded,
      foreground: validated ? AppColors.success : const Color(0xFFB45309),
      background: validated ? AppColors.successSoft : AppColors.goldSoft,
    );
  }
}
