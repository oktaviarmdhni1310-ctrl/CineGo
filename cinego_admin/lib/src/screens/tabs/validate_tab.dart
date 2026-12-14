import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../format.dart';

import '../../models.dart';
import '../../scope.dart';
import '../../store.dart';
import '../../ticket_codec.dart';
import '../../theme.dart';
import '../../widgets/ui.dart';
import 'camera_scan_panel.dart';

enum _ScanMode { camera, manual }

class ValidateTab extends StatefulWidget {
  const ValidateTab({super.key});

  @override
  State<ValidateTab> createState() => _ValidateTabState();
}

class _ValidateTabState extends State<ValidateTab> {
  final _codeController = TextEditingController();
  final _focusNode = FocusNode();

  bool _supportsCamera = false;
  _ScanMode _mode = _ScanMode.manual;
  ValidationResult? _result;

  @override
  void initState() {
    super.initState();
    _supportsCamera =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    _mode = _supportsCamera ? _ScanMode.camera : _ScanMode.manual;
  }

  @override
  void dispose() {
    _codeController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _validate(String raw) {
    final code = raw.trim();
    if (code.isEmpty) return;

    final result = StoreScope.read(context).validateTicket(code);
    setState(() => _result = result);

    if (result.isSuccess) {
      SystemSound.play(SystemSoundType.click);
      HapticFeedback.heavyImpact();
      _codeController.clear();
      if (_mode == _ScanMode.manual) _focusNode.requestFocus();
    } else {
      SystemSound.play(SystemSoundType.alert);
      HapticFeedback.vibrate();
    }
  }

  void _switchMode(_ScanMode mode) {
    setState(() => _mode = mode);
    if (mode == _ScanMode.manual) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focusNode.requestFocus();
      });
    }
  }

  void _showQr(Ticket ticket) {
    showDialog<void>(
      context: context,
      barrierColor: const Color(0x99101828),
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'E-Ticket ${ticket.customerName}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  ticket.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11, color: AppColors.muted),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: QrImageView(
                    data: TicketCodec.encode(ticket),
                    version: QrVersions.auto,
                    size: 208,
                    backgroundColor: Colors.white,
                    eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: AppColors.ink,
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SelectableText(
                  ticket.code,
                  style: const TextStyle(
                    fontSize: 14,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                _QrInfoRow(label: 'Kursi', value: ticket.seatLabel),
                _QrInfoRow(label: 'Studio', value: ticket.format),
                _QrInfoRow(label: 'Jadwal', value: ticket.datetime),
                _QrInfoRow(label: 'Total', value: rupiah(ticket.total)),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text('Tutup'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final compact = isCompact(context);

    return SingleChildScrollView(
      padding: EdgeInsets.all(pageGutter(context)),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PageHeader(
                title: 'Validasi & Scan E-Ticket',
                subtitle:
                    'Validasi tiket pengunjung lewat kamera, barcode gun, atau input kode manual.',
                icon: Icons.qr_code_scanner_rounded,
              ),
              const SizedBox(height: 14),
              _SyncServerCard(store: store),
              const SizedBox(height: 16),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.brandSoft,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(
                            Icons.confirmation_number_outlined,
                            size: 18,
                            color: AppColors.brand,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pemindaian E-Ticket',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'Satu tiket hanya dapat divalidasi satu kali.',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_supportsCamera && !compact)
                          _ModeSwitch(mode: _mode, onChanged: _switchMode),
                      ],
                    ),
                    if (_supportsCamera && compact) ...[
                      const SizedBox(height: 14),
                      _ModeSwitch(
                        mode: _mode,
                        onChanged: _switchMode,
                        fullWidth: true,
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (_supportsCamera && _mode == _ScanMode.camera)
                      CameraScanPanel(
                        onDetected: _validate,
                        onManualInput: () => _switchMode(_ScanMode.manual),
                      )
                    else
                      _ManualInput(
                        controller: _codeController,
                        focusNode: _focusNode,
                        onSubmit: _validate,
                        sampleCodes: [
                          for (final ticket in store.tickets.take(3))
                            ticket.code,
                        ],
                      ),
                    if (!_supportsCamera) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 15,
                              color: AppColors.muted,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Pemindaian kamera tersedia pada aplikasi Android. '
                                'Di Windows gunakan USB barcode gun atau input kode manual.',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.muted,
                                  height: 1.55,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      alignment: Alignment.topCenter,
                      child: _result == null
                          ? const SizedBox(width: double.infinity)
                          : Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: _ResultBanner(
                                result: _result!,
                                onDismiss: () => setState(() => _result = null),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Daftar E-Ticket Terdaftar',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'Tap QR untuk memperbesar, atau validasi langsung dari daftar.',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          StatusPill(
                            label:
                                '${store.validatedCount}/${store.tickets.length} tervalidasi',
                            foreground: AppColors.success,
                            background: AppColors.successSoft,
                            borderColor: const Color(0xFFD1FAE5),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    if (store.tickets.isEmpty)
                      const EmptyState(
                        icon: Icons.confirmation_number_outlined,
                        title: 'Belum ada e-ticket',
                        message:
                            'E-ticket akan muncul setelah pelanggan menyelesaikan pembelian.',
                      )
                    else
                      for (var i = 0; i < store.tickets.length; i++) ...[
                        _TicketRow(
                          ticket: store.tickets[i],
                          onValidate: () => _validate(store.tickets[i].code),
                          onShowQr: () => _showQr(store.tickets[i]),
                        ),
                        if (i != store.tickets.length - 1)
                          const Divider(height: 1),
                      ],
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

class _SyncServerCard extends StatelessWidget {
  const _SyncServerCard({required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    // localhost only works on the admin phone itself, so never show it as the
    // address to type into the customer app.
    final urls = store.serverUrls
        .where((url) => !url.contains('localhost'))
        .toList();
    final displayedUrls = urls.isEmpty ? store.serverUrls : urls;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.successSoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.sync_rounded,
                  size: 18,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Server Sinkronisasi',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Penghubung aplikasi pelanggan dan aplikasi admin.',
                      style: TextStyle(fontSize: 10, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              StatusPill(
                label: store.serverRunning ? 'AKTIF' : 'OFFLINE',
                foreground: store.serverRunning
                    ? AppColors.success
                    : AppColors.danger,
                background: store.serverRunning
                    ? AppColors.successSoft
                    : AppColors.dangerSoft,
                borderColor: store.serverRunning
                    ? const Color(0xFFD1FAE5)
                    : const Color(0xFFFECACA),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (store.serverRunning && displayedUrls.isNotEmpty) ...[
            const Text(
              'Masukkan salah satu alamat IP Wi-Fi ini di menu Akun aplikasi pelanggan:',
              style: TextStyle(
                fontSize: 10.5,
                color: AppColors.muted,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 7),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final url in displayedUrls) _ServerAddressChip(url: url),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Buka aplikasi pelanggan → Beranda → tombol Hubungkan → Cari '
              'Otomatis. Pastikan kedua HP di Wi-Fi yang sama dan aplikasi '
              'admin ini tetap terbuka. Bila tetap gagal, router mungkin '
              'memakai isolasi klien: nyalakan Hotspot di HP admin lalu '
              'sambungkan HP pelanggan ke hotspot tersebut.',
              style: TextStyle(
                fontSize: 10,
                color: AppColors.faint,
                height: 1.55,
              ),
            ),
          ] else
            Text(
              store.serverError ?? 'Server belum aktif.',
              style: TextStyle(
                fontSize: 10.5,
                color: store.serverError == null
                    ? AppColors.muted
                    : AppColors.danger,
                height: 1.55,
              ),
            ),
        ],
      ),
    );
  }
}

class _ServerAddressChip extends StatelessWidget {
  const _ServerAddressChip({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        await Clipboard.setData(ClipboardData(text: url));
        if (context.mounted) {
          showAppSnack(context, 'Alamat server disalin: $url');
        }
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.copy_rounded, size: 12, color: AppColors.muted),
            const SizedBox(width: 6),
            Text(
              url,
              style: const TextStyle(
                fontSize: 10,
                fontFamily: 'monospace',
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({
    required this.mode,
    required this.onChanged,
    this.fullWidth = false,
  });

  final _ScanMode mode;
  final ValueChanged<_ScanMode> onChanged;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
        children: [
          _ModeButton(
            label: 'Kamera',
            icon: Icons.photo_camera_outlined,
            selected: mode == _ScanMode.camera,
            onTap: () => onChanged(_ScanMode.camera),
            expanded: fullWidth,
          ),
          const SizedBox(width: 4),
          _ModeButton(
            label: 'Input Manual',
            icon: Icons.keyboard_outlined,
            selected: mode == _ScanMode.manual,
            onTap: () => onChanged(_ScanMode.manual),
            expanded: fullWidth,
          ),
        ],
      ),
    );
    return content;
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.expanded = false,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final child = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.brand : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: selected ? Colors.white : AppColors.muted,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
    return expanded ? Expanded(child: child) : child;
  }
}

class _ManualInput extends StatelessWidget {
  const _ManualInput({
    required this.controller,
    required this.focusNode,
    required this.onSubmit,
    required this.sampleCodes,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onSubmit;
  final List<String> sampleCodes;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isCompact(context))
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _field(),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: () => onSubmit(controller.text),
                icon: const Icon(Icons.verified_outlined, size: 18),
                label: const Text('Validasi Sekarang'),
              ),
            ],
          )
        else
          Row(
            children: [
              Expanded(child: _field()),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: () => onSubmit(controller.text),
                icon: const Icon(Icons.verified_outlined, size: 18),
                label: const Text('Validasi Sekarang'),
              ),
            ],
          ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 5),
              child: Icon(
                Icons.lightbulb_outline_rounded,
                size: 13,
                color: AppColors.faint,
              ),
            ),
            const SizedBox(width: 6),
            const Expanded(
              child: Text(
                'Dapat memakai USB barcode gun: arahkan kursor ke kolom di atas, '
                'sistem otomatis memvalidasi saat kode terkirim (Enter).',
                style: TextStyle(
                  fontSize: 10,
                  color: AppColors.faint,
                  height: 1.55,
                ),
              ),
            ),
          ],
        ),
        if (sampleCodes.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Kode contoh:',
                style: TextStyle(fontSize: 9.5, color: AppColors.muted),
              ),
              for (final code in sampleCodes)
                InkWell(
                  onTap: () {
                    controller.text = code;
                    focusNode.requestFocus();
                  },
                  borderRadius: BorderRadius.circular(7),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Text(
                      code,
                      style: const TextStyle(
                        fontSize: 9,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w700,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _field() {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      onSubmitted: onSubmit,
      textInputAction: TextInputAction.done,
      textCapitalization: TextCapitalization.none,
      inputFormatters: [_UpperCaseFormatter()],
      style: const TextStyle(
        fontSize: 13,
        fontFamily: 'monospace',
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
      decoration: InputDecoration(
        hintText: 'cth: CGV202611251930',
        prefixIcon: const Icon(Icons.barcode_reader, size: 19),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                onPressed: controller.clear,
                icon: const Icon(Icons.close_rounded, size: 16),
                tooltip: 'Bersihkan',
              ),
      ),
    );
  }
}

class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Signed QR payloads are case-sensitive. Only uppercase plain ticket
    // codes so a barcode gun can still paste a full QR payload safely.
    final isSignedPayload = newValue.text.trimLeft().toUpperCase().startsWith(
      'CINEGO1:',
    );
    final upper = isSignedPayload ? newValue.text : newValue.text.toUpperCase();
    return newValue.copyWith(
      text: upper,
      selection: TextSelection.collapsed(
        offset: newValue.selection.baseOffset.clamp(0, upper.length),
      ),
    );
  }
}

class _ResultBanner extends StatelessWidget {
  const _ResultBanner({required this.result, required this.onDismiss});

  final ValidationResult result;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final (background, border, accent, icon, title) = switch (result.verdict) {
      TicketVerdict.valid => (
        AppColors.successSoft,
        const Color(0xFFA7F3D0),
        AppColors.success,
        Icons.check_circle_rounded,
        'VALIDASI BERHASIL',
      ),
      TicketVerdict.alreadyUsed => (
        AppColors.goldSoft,
        const Color(0xFFFDE68A),
        const Color(0xFFB45309),
        Icons.warning_amber_rounded,
        'TIKET SUDAH DIVALIDASI',
      ),
      TicketVerdict.notFound => (
        AppColors.dangerSoft,
        const Color(0xFFFECACA),
        AppColors.danger,
        Icons.error_rounded,
        'TIKET TIDAK DITEMUKAN',
      ),
    };

    final ticket = result.ticket;
    final message = switch (result.verdict) {
      TicketVerdict.valid =>
        '${ticket!.title} • ${ticket.format} • Kursi ${ticket.seatLabel} '
            'a.n. ${ticket.customerName} diizinkan masuk studio.',
      TicketVerdict.alreadyUsed =>
        'E-Ticket ${ticket!.code} (${ticket.title} • Kursi ${ticket.seatLabel}) '
            'sudah pernah divalidasi sebelumnya dan tidak berlaku lagi. '
            'Pengunjung tidak boleh masuk dengan tiket ini.',
      TicketVerdict.notFound =>
        'Kode E-Ticket ${result.code} tidak ditemukan dalam sistem.',
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: accent),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.6,
                    fontWeight: FontWeight.w500,
                    color: accent,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: Icon(Icons.close_rounded, size: 16, color: accent),
            tooltip: 'Tutup',
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _TicketRow extends StatelessWidget {
  const _TicketRow({
    required this.ticket,
    required this.onValidate,
    required this.onShowQr,
  });

  final Ticket ticket;
  final VoidCallback onValidate;
  final VoidCallback onShowQr;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 720;

    final info = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onShowQr,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.line),
            ),
            child: QrImageView(
              data: TicketCodec.encode(ticket),
              version: QrVersions.auto,
              size: 46,
              backgroundColor: Colors.white,
              eyeStyle: const QrEyeStyle(
                eyeShape: QrEyeShape.square,
                color: AppColors.ink,
              ),
              dataModuleStyle: const QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: AppColors.ink,
              ),
            ),
          ),
        ),
        const SizedBox(width: 11),
        ExpectedSize(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      ticket.code,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w700,
                        color: AppColors.muted,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusPill(
                    label: ticket.isValidated ? 'Tervalidasi' : 'Belum masuk',
                    dense: true,
                    icon: ticket.isValidated
                        ? Icons.check_circle_outline_rounded
                        : Icons.schedule_rounded,
                    foreground: ticket.isValidated
                        ? AppColors.success
                        : const Color(0xFFB45309),
                    background: ticket.isValidated
                        ? AppColors.successSoft
                        : AppColors.goldSoft,
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                ticket.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${ticket.customerName} • ${ticket.datetime}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10, color: AppColors.muted),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  StatusPill(
                    label: 'Kursi ${ticket.seatLabel}',
                    dense: true,
                    foreground: AppColors.brand,
                    background: AppColors.brandSoft.withValues(alpha: 0.55),
                  ),
                  StatusPill(
                    label: ticket.format,
                    dense: true,
                    foreground: AppColors.muted,
                    background: AppColors.surfaceMuted,
                    borderColor: AppColors.line,
                  ),
                  StatusPill(
                    label: ticket.method,
                    dense: true,
                    foreground: AppColors.muted,
                    background: AppColors.surfaceMuted,
                    borderColor: AppColors.line,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton.icon(
          onPressed: onValidate,
          icon: const Icon(Icons.qr_code_scanner_rounded, size: 15),
          label: const Text('Simulasi'),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.muted,
            textStyle: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 4),
        if (ticket.isValidated)
          const StatusPill(
            label: 'Tidak dapat dipakai ulang',
            dense: true,
            icon: Icons.lock_outline_rounded,
            foreground: AppColors.danger,
            background: AppColors.dangerSoft,
            borderColor: Color(0xFFFECACA),
          )
        else
          FilledButton(
            onPressed: onValidate,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 34),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              backgroundColor: AppColors.success,
              textStyle: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: const Text('Validasi Tiket'),
          ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                info,
                const SizedBox(height: 10),
                Align(alignment: Alignment.centerRight, child: actions),
              ],
            )
          : Row(
              children: [
                Expanded(child: info),
                const SizedBox(width: 10),
                actions,
              ],
            ),
    );
  }
}

/// Keeps a column inside a [Row] from overflowing in dense lists.
class ExpectedSize extends StatelessWidget {
  const ExpectedSize({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Expanded(child: child);
  }
}

class _QrInfoRow extends StatelessWidget {
  const _QrInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          SizedBox(
            width: 62,
            child: Text(
              label,
              style: const TextStyle(fontSize: 10, color: AppColors.muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
