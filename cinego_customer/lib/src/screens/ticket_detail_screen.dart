import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../format.dart';
import '../scope.dart';
import '../ticket_codec.dart';
import '../theme.dart';
import '../widgets/poster.dart';
import '../widgets/ui.dart';

class TicketDetailScreen extends StatefulWidget {
  const TicketDetailScreen({super.key, required this.ticketCode});

  final String ticketCode;

  @override
  State<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends State<TicketDetailScreen> {
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh(silent: true);
    });
  }

  Future<void> _refresh({bool silent = false}) async {
    if (_syncing) return;
    _syncing = true;
    final ok = await StoreScope.read(context).refreshTickets();
    if (!mounted) return;
    _syncing = false;
    if (!silent) {
      showAppSnack(
        context,
        ok
            ? 'Status tiket diperbarui.'
            : 'Server admin tidak terjangkau. Menampilkan status lokal.',
        error: !ok,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final ticket = store.tickets
        .where((t) => t.code == widget.ticketCode)
        .firstOrNull;

    return Scaffold(
      backgroundColor: AppColors.ink,
      appBar: AppBar(
        backgroundColor: AppColors.ink,
        foregroundColor: Colors.white,
        title: const Text('E-Ticket', style: TextStyle(color: Colors.white)),
        actions: [
          IconButton(
            onPressed: () => _refresh(),
            tooltip: 'Perbarui status',
            icon: const Icon(Icons.sync_rounded, color: Colors.white),
          ),
        ],
      ),
      body: ticket == null
          ? const Center(
              child: Text(
                'Tiket tidak ditemukan',
                style: TextStyle(color: Colors.white),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  Poster(
                                    url: ticket.poster,
                                    width: 72,
                                    height: 104,
                                    radius: 12,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          ticket.title,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            height: 1.3,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          ticket.datetime,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.muted,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        StatusPill(
                                          label: ticket.format,
                                          foreground: AppColors.brand,
                                          background: AppColors.brandSoft,
                                          dense: true,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _DashedDivider(),
                            Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                children: [
                                  Container(
                                    width: 234,
                                    height: 234,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: AppColors.line),
                                    ),
                                    child: ticket.isValidated
                                        ? const _UsedQrPanel()
                                        : QrImageView(
                                            data: TicketCodec.encode(ticket),
                                            version: QrVersions.auto,
                                            size: 210,
                                            backgroundColor: Colors.white,
                                            eyeStyle: const QrEyeStyle(
                                              eyeShape: QrEyeShape.square,
                                              color: AppColors.ink,
                                            ),
                                            dataModuleStyle:
                                                const QrDataModuleStyle(
                                                  dataModuleShape:
                                                      QrDataModuleShape.square,
                                                  color: AppColors.ink,
                                                ),
                                          ),
                                  ),
                                  const SizedBox(height: 14),
                                  const Text(
                                    'Kode E-Ticket',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  SelectableText(
                                    ticket.code,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      fontFamily: 'monospace',
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  StatusPill(
                                    label: ticket.isValidated
                                        ? 'TERVALIDASI'
                                        : 'BELUM TERVALIDASI',
                                    foreground: ticket.isValidated
                                        ? AppColors.success
                                        : const Color(0xFFB45309),
                                    background: ticket.isValidated
                                        ? AppColors.successSoft
                                        : AppColors.goldSoft,
                                    icon: ticket.isValidated
                                        ? Icons.verified_rounded
                                        : Icons.schedule_rounded,
                                  ),
                                ],
                              ),
                            ),
                            const Divider(height: 1),
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                children: [
                                  _Info(
                                    label: 'Pelanggan',
                                    value: ticket.customerName,
                                  ),
                                  _Info(
                                    label: 'Kursi',
                                    value: ticket.seatLabel,
                                    valueColor: AppColors.brand,
                                  ),
                                  _Info(label: 'Metode', value: ticket.method),
                                  _Info(
                                    label: 'Total',
                                    value: rupiah(ticket.total),
                                    valueColor: AppColors.success,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        ticket.isValidated
                            ? 'Tiket ini sudah divalidasi dan tidak berlaku lagi. '
                                  'Setiap tiket hanya dapat digunakan satu kali.'
                            : 'Tunjukkan QR code ini ke petugas/admin untuk divalidasi. '
                                  'QR hanya dapat dipakai satu kali; setelah discan, '
                                  'tiket otomatis tidak berlaku.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFB6BDC8),
                          fontSize: 11.5,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _UsedQrPanel extends StatelessWidget {
  const _UsedQrPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.block_rounded, size: 46, color: AppColors.danger),
          SizedBox(height: 10),
          Text(
            'TERVALIDASI',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.danger,
              letterSpacing: 0.6,
            ),
          ),
          SizedBox(height: 4),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'QR code ini tidak berlaku lagi.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10.5, color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 24,
          decoration: const BoxDecoration(
            color: AppColors.ink,
            borderRadius: BorderRadius.horizontal(right: Radius.circular(12)),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) => Row(
              children: List.generate(
                (c.maxWidth / 10).floor(),
                (i) => Expanded(
                  child: Container(
                    height: 1,
                    color: i.isEven ? AppColors.line : Colors.transparent,
                  ),
                ),
              ),
            ),
          ),
        ),
        Container(
          width: 12,
          height: 24,
          decoration: const BoxDecoration(
            color: AppColors.ink,
            borderRadius: BorderRadius.horizontal(left: Radius.circular(12)),
          ),
        ),
      ],
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 88,
            child: Text(
              label,
              style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: valueColor ?? AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
