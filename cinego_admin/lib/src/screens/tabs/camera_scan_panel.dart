import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../theme.dart';

/// Camera based QR/barcode scanner, only mounted on Android/iOS.
class CameraScanPanel extends StatefulWidget {
  const CameraScanPanel({
    super.key,
    required this.onDetected,
    this.onManualInput,
  });

  final ValueChanged<String> onDetected;
  final VoidCallback? onManualInput;

  @override
  State<CameraScanPanel> createState() => _CameraScanPanelState();
}

class _CameraScanPanelState extends State<CameraScanPanel> {
  late final MobileScannerController _controller = MobileScannerController(
    autoStart: true,
    detectionSpeed: DetectionSpeed.normal,
    formats: const [
      BarcodeFormat.qrCode,
      BarcodeFormat.code128,
      BarcodeFormat.code39,
      BarcodeFormat.code93,
      BarcodeFormat.ean13,
    ],
  );

  bool _active = false;
  bool _torch = false;
  String? _lastCode;
  DateTime _lastAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleDetection(BarcodeCapture capture) {
    if (capture.barcodes.isEmpty) return;
    final raw = capture.barcodes.first.rawValue;
    if (raw == null || raw.trim().isEmpty) return;

    final code = raw.trim();
    final now = DateTime.now();
    if (code == _lastCode &&
        now.difference(_lastAt) < const Duration(seconds: 5)) {
      return;
    }
    _lastCode = code;
    _lastAt = now;
    HapticFeedback.mediumImpact();
    widget.onDetected(code);
  }

  Future<void> _toggleTorch() async {
    try {
      await _controller.toggleTorch();
      setState(() => _torch = !_torch);
    } catch (_) {
      // Torch is not available on every device.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: 300,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: const Color(0xFF0B0B0D),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.inkLine, width: 2),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_active)
                MobileScanner(
                  controller: _controller,
                  onDetect: _handleDetection,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error) => _CameraMessage(
                    icon: Icons.videocam_off_outlined,
                    title: 'Kamera tidak dapat diakses',
                    message:
                        'Periksa izin kamera pada pengaturan perangkat, lalu coba lagi.',
                    detail: error.errorCode.name,
                  ),
                )
              else
                const _CameraMessage(
                  icon: Icons.qr_code_scanner_rounded,
                  title: 'Kamera Scanner Siap Digunakan',
                  message:
                      'Aktifkan kamera lalu arahkan ke QR atau barcode pada E-Ticket pengunjung.',
                ),
              if (_active) ...[
                const Center(child: _ScanFrame()),
                Positioned(
                  top: 12,
                  right: 12,
                  child: IconButton(
                    onPressed: _toggleTorch,
                    icon: Icon(
                      _torch ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                      size: 19,
                      color: Colors.white,
                    ),
                    tooltip: 'Senter',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black.withValues(alpha: 0.45),
                    ),
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 14,
                  child: Text(
                    'Posisikan kode di dalam kotak pemindai',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: [
            if (!_active)
              FilledButton.icon(
                onPressed: () => setState(() {
                  _active = true;
                  _lastCode = null;
                }),
                icon: const Icon(Icons.play_arrow_rounded, size: 19),
                label: const Text('Aktifkan Kamera'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.success,
                ),
              )
            else
              FilledButton.icon(
                onPressed: () => setState(() => _active = false),
                icon: const Icon(Icons.stop_rounded, size: 19),
                label: const Text('Hentikan Kamera'),
                style: FilledButton.styleFrom(backgroundColor: AppColors.ink),
              ),
            OutlinedButton.icon(
              onPressed: () {
                setState(() => _active = false);
                widget.onManualInput?.call();
              },
              icon: const Icon(Icons.keyboard_alt_outlined, size: 17),
              label: const Text('Input Manual'),
            ),
          ],
        ),
      ],
    );
  }
}

class _ScanFrame extends StatelessWidget {
  const _ScanFrame();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      height: 220,
      child: Stack(
        children: [
          for (final alignment in [
            Alignment.topLeft,
            Alignment.topRight,
            Alignment.bottomLeft,
            Alignment.bottomRight,
          ])
            Align(
              alignment: alignment,
              child: _Corner(alignment: alignment),
            ),
          Center(
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white24),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Corner extends StatelessWidget {
  const _Corner({required this.alignment});

  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final isTop = alignment.y < 0;
    final isLeft = alignment.x < 0;
    const side = BorderSide(color: Color(0xFFF59E0B), width: 3.5);
    return SizedBox(
      width: 30,
      height: 30,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(isTop && isLeft ? 16 : 0),
            topRight: Radius.circular(isTop && !isLeft ? 16 : 0),
            bottomLeft: Radius.circular(!isTop && isLeft ? 16 : 0),
            bottomRight: Radius.circular(!isTop && !isLeft ? 16 : 0),
          ),
          border: Border(
            top: isTop ? side : BorderSide.none,
            bottom: isTop ? BorderSide.none : side,
            left: isLeft ? side : BorderSide.none,
            right: isLeft ? BorderSide.none : side,
          ),
        ),
      ),
    );
  }
}

class _CameraMessage extends StatelessWidget {
  const _CameraMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.detail,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, size: 26, color: AppColors.gold),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF9CA3AF),
                fontSize: 10.5,
                height: 1.55,
              ),
            ),
            if (detail != null) ...[
              const SizedBox(height: 6),
              Text(
                detail!,
                style: const TextStyle(
                  color: Color(0xFF6B7280),
                  fontSize: 9,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
