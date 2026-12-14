import 'package:intl/intl.dart';

final NumberFormat _rupiahFormat = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);

/// Full currency, e.g. `Rp 170.000`.
String rupiah(num value) => _rupiahFormat.format(value);

/// Short currency used on dense stat cards, e.g. `Rp 1,2 jt`.
String rupiahShort(num value) {
  final v = value.toDouble();
  if (v >= 1000000000) {
    return 'Rp ${(v / 1000000000).toStringAsFixed(1).replaceAll('.', ',')} M';
  }
  if (v >= 1000000) {
    return 'Rp ${(v / 1000000).toStringAsFixed(1).replaceAll('.', ',')} jt';
  }
  if (v >= 1000) {
    return 'Rp ${(v / 1000).toStringAsFixed(0)} rb';
  }
  return rupiah(v);
}

/// `150000` -> `150.000` (used inside price inputs).
String thousands(num value) =>
    NumberFormat.decimalPattern('id_ID').format(value);

String initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  if (parts.isEmpty) return '?';
  final letters = parts.take(2).map((p) => p.substring(0, 1)).join();
  return letters.toUpperCase();
}

String firstName(String name) => name.trim().split(RegExp(r'\s+')).first;

String maskPassword(String value) => '•' * value.length.clamp(4, 12).toInt();

const List<String> _monthNames = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', //
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

/// `26 Nov 2026` - same date format used by the original admin panel.
String formatDateId(DateTime date) =>
    '${date.day} ${_monthNames[date.month - 1]} ${date.year}';

String formatTimeId(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
