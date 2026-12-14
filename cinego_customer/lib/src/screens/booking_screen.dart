import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../scope.dart';
import '../theme.dart';
import '../widgets/poster.dart';
import '../widgets/ui.dart';
import 'ticket_detail_screen.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key, required this.movieId});

  final int movieId;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  int _step = 0; // 0 schedule, 1 seats, 2 summary, 3 payment, 4 success
  late String _date;
  String _format = 'Reguler 2D';
  String _time = '12:15';
  int _price = 60000;
  final Set<String> _selectedSeats = {};
  String _method = 'GoPay';
  Ticket? _createdTicket;
  bool _processing = false;
  int _syncState = 0; // 0 = syncing, 1 = synced, 2 = offline

  static const _dates = [
    '26 Nov 2026',
    '27 Nov 2026',
    '28 Nov 2026',
    '29 Nov 2026',
  ];
  static const _dateLabels = ['Hari Ini', 'Jum', 'Sab', 'Min'];

  @override
  void initState() {
    super.initState();
    _date = _dates.first;
  }

  Movie? _movie(BuildContext context) {
    final store = StoreScope.of(context);
    for (final m in store.movies) {
      if (m.id == widget.movieId) return m;
    }
    return null;
  }

  void _pickTime(String format, int price, String time) {
    setState(() {
      _format = format;
      _price = price;
      _time = time;
    });
  }

  void _toggleSeat(String code) {
    setState(() {
      if (_selectedSeats.contains(code)) {
        _selectedSeats.remove(code);
      } else {
        _selectedSeats.add(code);
      }
    });
  }

  Future<void> _pay() async {
    final movie = _movie(context);
    if (movie == null) return;
    setState(() => _processing = true);
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    final seats = _selectedSeats.toList()..sort();
    final ticket = StoreScope.read(context).createTicket(
      movie: movie,
      datetime: '$_date • $_time',
      format: _format,
      seats: seats,
      method: _method,
      total: seats.length * _price,
    );
    setState(() {
      _processing = false;
      _createdTicket = ticket;
      _step = 4;
      _syncState = 0;
    });

    final synced = await StoreScope.read(context).syncTicket(ticket);
    if (!mounted) return;
    setState(() => _syncState = synced ? 1 : 2);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final movie = _movie(context);
    if (movie == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Film tidak ditemukan')),
      );
    }

    final titles = [
      'Jadwal Tayang',
      'Pilih Kursi',
      'Ringkasan Pesanan',
      'Pembayaran',
      'Berhasil',
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_step]),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (_step == 0 || _step == 4) {
              Navigator.of(context).pop();
            } else {
              setState(() => _step -= 1);
            }
          },
        ),
      ),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: switch (_step) {
            0 => _ScheduleStep(
              key: const ValueKey(0),
              movie: movie,
              dates: _dates,
              dateLabels: _dateLabels,
              selectedDate: _date,
              selectedFormat: _format,
              selectedTime: _time,
              price: _price,
              schedules: store.schedules,
              prices: store.prices,
              occupiedCount: store.occupiedSeats.length,
              onDate: (d) => setState(() => _date = d),
              onPick: _pickTime,
              onNext: () => setState(() => _step = 1),
            ),
            1 => _SeatStep(
              key: const ValueKey(1),
              movie: movie,
              meta: '$_date • $_time • $_format',
              occupied: store.occupiedSeats.toSet(),
              selected: _selectedSeats,
              price: _price,
              onToggle: _toggleSeat,
              onNext: () {
                if (_selectedSeats.isEmpty) {
                  showAppSnack(context, 'Pilih minimal 1 kursi.', error: true);
                  return;
                }
                setState(() => _step = 2);
              },
            ),
            2 => _SummaryStep(
              key: const ValueKey(2),
              movie: movie,
              date: _date,
              time: _time,
              format: _format,
              seats: (_selectedSeats.toList()..sort()),
              price: _price,
              customerName: store.currentUser?.name ?? '-',
              onNext: () => setState(() => _step = 3),
            ),
            3 => _PaymentStep(
              key: const ValueKey(3),
              total: _selectedSeats.length * _price,
              method: _method,
              processing: _processing,
              onMethod: (m) => setState(() => _method = m),
              onPay: _pay,
            ),
            _ => _SuccessStep(
              key: const ValueKey(4),
              ticket: _createdTicket!,
              syncState: _syncState,
              onView: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (_) =>
                        TicketDetailScreen(ticketCode: _createdTicket!.code),
                  ),
                );
              },
              onHome: () => Navigator.of(context).popUntil((r) => r.isFirst),
            ),
          },
        ),
      ),
    );
  }
}

class _ScheduleStep extends StatelessWidget {
  const _ScheduleStep({
    super.key,
    required this.movie,
    required this.dates,
    required this.dateLabels,
    required this.selectedDate,
    required this.selectedFormat,
    required this.selectedTime,
    required this.price,
    required this.schedules,
    required this.prices,
    required this.occupiedCount,
    required this.onDate,
    required this.onPick,
    required this.onNext,
  });

  final Movie movie;
  final List<String> dates;
  final List<String> dateLabels;
  final String selectedDate;
  final String selectedFormat;
  final String selectedTime;
  final int price;
  final Map<String, List<String>> schedules;
  final Map<String, int> prices;
  final int occupiedCount;
  final ValueChanged<String> onDate;
  final void Function(String format, int price, String time) onPick;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final avail = 80 - occupiedCount;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Poster(url: movie.poster, width: 72, height: 104, radius: 12),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    movie.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${movie.duration} • ${movie.primaryGenre}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  StatusPill(
                    label: '$avail / 80 kursi tersedia',
                    foreground: AppColors.success,
                    background: AppColors.successSoft,
                    icon: Icons.event_seat_outlined,
                    dense: true,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const Text(
          'Pilih Tanggal',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < dates.length; i++)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: i == dates.length - 1 ? 0 : 8,
                  ),
                  child: InkWell(
                    onTap: () => onDate(dates[i]),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: selectedDate == dates[i]
                            ? AppColors.brand
                            : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selectedDate == dates[i]
                              ? AppColors.brand
                              : AppColors.line,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            dateLabels[i],
                            style: TextStyle(
                              fontSize: 10,
                              color: selectedDate == dates[i]
                                  ? Colors.white70
                                  : AppColors.muted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            dates[i].split(' ').take(2).join(' '),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: selectedDate == dates[i]
                                  ? Colors.white
                                  : AppColors.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        const Text(
          'Pilih Studio & Jam',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        for (final studio in Studio.values) ...[
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        studio.label,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      rupiah(prices[studio.key] ?? studio.defaultPrice),
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final time
                        in schedules[studio.key] ?? const <String>[])
                      _TimeChip(
                        time: time,
                        selected:
                            selectedFormat == studio.label &&
                            selectedTime == time,
                        onTap: () => onPick(
                          studio.label,
                          prices[studio.key] ?? studio.defaultPrice,
                          time,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$selectedFormat • $selectedTime',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      rupiah(price),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton(onPressed: onNext, child: const Text('Pilih Kursi')),
            ],
          ),
        ),
      ],
    );
  }
}

class _TimeChip extends StatelessWidget {
  const _TimeChip({
    required this.time,
    required this.selected,
    required this.onTap,
  });
  final String time;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.brand : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.brand : AppColors.line,
          ),
        ),
        child: Text(
          time,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.text,
          ),
        ),
      ),
    );
  }
}

class _SeatStep extends StatelessWidget {
  const _SeatStep({
    super.key,
    required this.movie,
    required this.meta,
    required this.occupied,
    required this.selected,
    required this.price,
    required this.onToggle,
    required this.onNext,
  });

  final Movie movie;
  final String meta;
  final Set<String> occupied;
  final Set<String> selected;
  final int price;
  final ValueChanged<String> onToggle;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final rows = ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H'];
    final total = selected.length * price;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            children: [
              Text(
                movie.title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                meta,
                style: const TextStyle(fontSize: 11, color: AppColors.muted),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'LAYAR BIOSKOP',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.muted,
                    letterSpacing: 2,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Wrap(
                spacing: 12,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  _Legend(color: Color(0xFFE5E7EB), label: 'Tersedia'),
                  _Legend(color: AppColors.brand, label: 'Dipilih'),
                  _Legend(color: Color(0xFF9CA3AF), label: 'Terisi'),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                for (final row in rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 18,
                          child: Text(
                            row,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                        for (var c = 1; c <= 10; c++) ...[
                          if (c == 6) const SizedBox(width: 10),
                          _SeatTile(
                            code: '$row$c',
                            occupied: occupied.contains('$row$c'),
                            selected: selected.contains('$row$c'),
                            onTap: () => onToggle('$row$c'),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selected.isEmpty
                          ? 'Belum ada kursi dipilih'
                          : 'Kursi: ${(selected.toList()..sort()).join(', ')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      rupiah(total),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton(onPressed: onNext, child: const Text('Lanjut')),
            ],
          ),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppColors.muted),
        ),
      ],
    );
  }
}

class _SeatTile extends StatelessWidget {
  const _SeatTile({
    required this.code,
    required this.occupied,
    required this.selected,
    required this.onTap,
  });
  final String code;
  final bool occupied;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final bg = occupied
        ? const Color(0xFF9CA3AF)
        : selected
        ? AppColors.brand
        : const Color(0xFFE5E7EB);
    final fg = occupied || selected ? Colors.white : AppColors.text;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: InkWell(
        onTap: occupied ? null : onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            code.substring(1),
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryStep extends StatelessWidget {
  const _SummaryStep({
    super.key,
    required this.movie,
    required this.date,
    required this.time,
    required this.format,
    required this.seats,
    required this.price,
    required this.customerName,
    required this.onNext,
  });
  final Movie movie;
  final String date;
  final String time;
  final String format;
  final List<String> seats;
  final int price;
  final String customerName;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final total = seats.length * price;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Poster(url: movie.poster, width: 64, height: 92, radius: 10),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          movie.title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$date • $time',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        StatusPill(
                          label: format,
                          foreground: AppColors.brand,
                          background: AppColors.brandSoft,
                          dense: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              _Row('Pemesan', customerName),
              _Row('Kursi', seats.join(', ')),
              _Row('Jumlah', '${seats.length} Tiket'),
              _Row('Harga', rupiah(price)),
              const Divider(height: 24),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Total Pembayaran',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    rupiah(total),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.brand,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: onNext,
          child: const Text('Konfirmasi & Pilih Pembayaran'),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentStep extends StatelessWidget {
  const _PaymentStep({
    super.key,
    required this.total,
    required this.method,
    required this.processing,
    required this.onMethod,
    required this.onPay,
  });
  final int total;
  final String method;
  final bool processing;
  final ValueChanged<String> onMethod;
  final VoidCallback onPay;

  static const _methods = [
    ('GoPay', Icons.account_balance_wallet_outlined),
    ('OVO', Icons.account_balance_wallet_outlined),
    ('DANA', Icons.account_balance_wallet_outlined),
    ('ShopeePay', Icons.account_balance_wallet_outlined),
    ('Transfer Bank', Icons.account_balance_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pilih Metode Pembayaran',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              const Text(
                'Simulasi pembayaran & verifikasi transaksi.',
                style: TextStyle(fontSize: 11, color: AppColors.muted),
              ),
              const SizedBox(height: 14),
              RadioGroup<String>(
                groupValue: method,
                onChanged: (v) {
                  if (v != null) onMethod(v);
                },
                child: Column(
                  children: [
                    for (final m in _methods)
                      RadioListTile<String>(
                        value: m.$1,
                        contentPadding: EdgeInsets.zero,
                        activeColor: AppColors.brand,
                        title: Text(
                          m.$1,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        secondary: Icon(m.$2, color: AppColors.muted),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Total Bayar',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                rupiah(total),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.brand,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: processing ? null : onPay,
          child: processing
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Bayar & Verifikasi Pembayaran'),
        ),
      ],
    );
  }
}

class _SuccessStep extends StatelessWidget {
  const _SuccessStep({
    super.key,
    required this.ticket,
    required this.syncState,
    required this.onView,
    required this.onHome,
  });

  final Ticket ticket;
  final int syncState;
  final VoidCallback onView;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: AppColors.successSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              color: AppColors.success,
              size: 40,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Pembayaran Terverifikasi!',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'E-Ticket QR Code berhasil dibuat. Tunjukkan QR ini ke petugas/admin untuk validasi.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.muted,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 20),
          AppCard(
            child: Column(
              children: [
                const Text(
                  'Kode E-Ticket',
                  style: TextStyle(fontSize: 11, color: AppColors.muted),
                ),
                const SizedBox(height: 4),
                Text(
                  ticket.code,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${ticket.method} • ${rupiah(ticket.total)}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (syncState == 0)
                const SizedBox(
                  width: 13,
                  height: 13,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Icon(
                  syncState == 1
                      ? Icons.cloud_done_rounded
                      : Icons.cloud_off_rounded,
                  size: 15,
                  color: syncState == 1
                      ? AppColors.success
                      : const Color(0xFFB45309),
                ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  syncState == 0
                      ? 'Menyinkronkan tiket ke aplikasi admin...'
                      : syncState == 1
                      ? 'Tiket tersinkron ke aplikasi admin.'
                      : 'Server admin belum terjangkau. QR tetap dapat discan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: syncState == 1
                        ? AppColors.success
                        : const Color(0xFFB45309),
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onView,
              icon: const Icon(Icons.qr_code_2_rounded),
              label: const Text('Lihat E-Ticket QR'),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onHome,
              child: const Text('Kembali ke Beranda'),
            ),
          ),
        ],
      ),
    );
  }
}
