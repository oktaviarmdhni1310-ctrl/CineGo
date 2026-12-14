import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../format.dart';
import '../../models.dart';
import '../../scope.dart';
import '../../theme.dart';
import '../../widgets/ui.dart';

class PricesTab extends StatefulWidget {
  const PricesTab({super.key});

  @override
  State<PricesTab> createState() => _PricesTabState();
}

class _PricesTabState extends State<PricesTab> {
  final _formKey = GlobalKey<FormState>();
  final Map<Studio, TextEditingController> _controllers = {};
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final store = StoreScope.of(context);
    for (final studio in Studio.values) {
      _controllers[studio] = TextEditingController(
        text: thousands(store.prices[studio.key] ?? studio.defaultPrice),
      );
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  int _parse(Studio studio) {
    final raw = _controllers[studio]!.text.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(raw) ?? 0;
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    StoreScope.read(context).savePrices({
      for (final studio in Studio.values) studio.key: _parse(studio),
    });
    showAppSnack(context, 'Harga tiket berhasil diperbarui.', success: true);
  }

  void _reset() {
    for (final studio in Studio.values) {
      _controllers[studio]!.text = thousands(studio.defaultPrice);
    }
    setState(() {});
    showAppSnack(context, 'Harga dikembalikan ke nilai bawaan.');
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 900;

    final formCard = AppCard(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.local_offer_outlined,
                  size: 17,
                  color: AppColors.brand,
                ),
                SizedBox(width: 7),
                Text(
                  'Harga Tiket Studio',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Harga berlaku untuk semua film pada tipe studio terkait.',
              style: TextStyle(fontSize: 11, color: AppColors.muted),
            ),
            const SizedBox(height: 18),
            for (final studio in Studio.values) ...[
              _PriceRow(
                studio: studio,
                controller: _controllers[studio]!,
                onChanged: (_) => setState(() {}),
                validator: (value) =>
                    _parse(studio) <= 0 ? 'Harga harus lebih dari 0' : null,
              ),
              if (studio != Studio.values.last) const SizedBox(height: 10),
            ],
            const SizedBox(height: 20),
            const Divider(height: 1),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _reset,
                    icon: const Icon(Icons.restart_alt_rounded, size: 17),
                    label: const Text('Nilai Bawaan'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.save_outlined, size: 17),
                    label: const Text('Simpan Perubahan Harga'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    final previewCard = _PricePreview(
      reguler: _parse(Studio.reguler),
      imax: _parse(Studio.imax),
      premier: _parse(Studio.premier),
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(pageGutter(context)),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PageHeader(
                title: 'Harga Tiket',
                subtitle:
                    'Tentukan harga tiket untuk setiap tipe studio. Perubahan langsung berlaku pada transaksi berikutnya.',
                icon: Icons.local_offer_outlined,
              ),
              const SizedBox(height: 18),
              if (compact) ...[
                formCard,
                const SizedBox(height: 14),
                previewCard,
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 5, child: formCard),
                    const SizedBox(width: 14),
                    Expanded(flex: 4, child: previewCard),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.studio,
    required this.controller,
    required this.onChanged,
    required this.validator,
  });

  final Studio studio;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final FormFieldValidator<String> validator;

  IconData get _icon => switch (studio) {
    Studio.reguler => Icons.chair_outlined,
    Studio.imax => Icons.aspect_ratio_rounded,
    Studio.premier => Icons.weekend_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < 420;
        final info = Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.brandSoft.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(_icon, size: 18, color: AppColors.brand),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    studio.label,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    studio.tagline,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 9.5,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

        final field = TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.right,
          validator: validator,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            _ThousandsFormatter(),
          ],
          onChanged: onChanged,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          decoration: const InputDecoration(
            prefixText: 'Rp ',
            prefixStyle: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
            contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          ),
        );

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [info, const SizedBox(height: 10), field],
                )
              : Row(
                  children: [
                    Expanded(child: info),
                    const SizedBox(width: 12),
                    SizedBox(width: 170, child: field),
                  ],
                ),
        );
      },
    );
  }
}

/// Formats digits as Indonesian thousands while typing (`60000` -> `60.000`).
class _ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(text: '');
    }
    final formatted = thousands(int.parse(digits));
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _PricePreview extends StatelessWidget {
  const _PricePreview({
    required this.reguler,
    required this.imax,
    required this.premier,
  });

  final int reguler;
  final int imax;
  final int premier;

  @override
  Widget build(BuildContext context) {
    final prices = {
      Studio.reguler: reguler,
      Studio.imax: imax,
      Studio.premier: premier,
    };
    final valid = prices.values.where((value) => value > 0).toList();
    final average = valid.isEmpty
        ? 0
        : (valid.reduce((a, b) => a + b) / valid.length).round();
    final highest = valid.isEmpty ? 0 : valid.reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.inkLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.receipt_long_outlined,
                size: 16,
                color: AppColors.gold,
              ),
              SizedBox(width: 7),
              Text(
                'Pratinjau Harga',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Tampilan harga seperti yang dilihat pelanggan.',
            style: TextStyle(fontSize: 10, color: Color(0xFF8B93A1)),
          ),
          const SizedBox(height: 18),
          for (final entry in prices.entries) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    entry.key.label,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFFCBD5E1),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Text(
                  rupiah(entry.value),
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 9),
              child: Divider(height: 1, color: Colors.white10),
            ),
          ],
          Row(
            children: [
              Expanded(
                child: Text(
                  'Rata-rata',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
              ),
              Text(
                rupiah(average),
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.gold,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.trending_up_rounded,
                  size: 15,
                  color: AppColors.success,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Harga tertinggi ${rupiah(highest)} per tiket.',
                    style: const TextStyle(
                      fontSize: 9.5,
                      color: Color(0xFFCBD5E1),
                      height: 1.5,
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
