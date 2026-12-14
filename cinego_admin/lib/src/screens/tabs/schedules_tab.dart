import 'package:flutter/material.dart';

import '../../format.dart';
import '../../models.dart';
import '../../scope.dart';
import '../../theme.dart';
import '../../widgets/ui.dart';

class SchedulesTab extends StatefulWidget {
  const SchedulesTab({super.key});

  @override
  State<SchedulesTab> createState() => _SchedulesTabState();
}

class _SchedulesTabState extends State<SchedulesTab> {
  Studio _studio = Studio.reguler;
  TimeOfDay _time = const TimeOfDay(hour: 12, minute: 0);

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      helpText: 'Pilih jam tayang',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: Theme(
          data: Theme.of(context).copyWith(
            timePickerTheme: const TimePickerThemeData(
              backgroundColor: Colors.white,
            ),
          ),
          child: child!,
        ),
      ),
    );
    if (picked != null) setState(() => _time = picked);
  }

  void _add() {
    final time =
        '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';
    final added = StoreScope.read(context).addSchedule(_studio, time);
    if (!added) {
      showAppSnack(
        context,
        'Jam $time sudah terdaftar untuk ${_studio.label}.',
        error: true,
      );
      return;
    }
    showAppSnack(
      context,
      'Jam tayang $time ditambahkan ke ${_studio.label}.',
      success: true,
    );
  }

  Future<void> _remove(Studio studio, int index, String time) async {
    final removed = StoreScope.read(context).removeSchedule(studio, index);
    if (!mounted) return;
    if (!removed) {
      showAppSnack(
        context,
        'Minimal harus tersisa satu jam tayang per studio.',
        error: true,
      );
      return;
    }
    showAppSnack(context, 'Jam $time dihapus dari ${studio.label}.');
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final schedules = store.schedules;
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
                title: 'Jadwal Tayang',
                subtitle:
                    'Atur jam tayang untuk setiap tipe studio. Perubahan langsung dipakai pada penjualan tiket.',
                icon: Icons.schedule_rounded,
              ),
              const SizedBox(height: 18),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.add_circle_outline_rounded,
                          size: 17,
                          color: AppColors.brand,
                        ),
                        SizedBox(width: 7),
                        Text(
                          'Tambah Jam Tayang',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Pilih studio dan jam tayang, lalu tambahkan ke jadwal.',
                      style: TextStyle(fontSize: 11, color: AppColors.muted),
                    ),
                    const SizedBox(height: 16),
                    if (compact)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppDropdown<Studio>(
                            label: 'Tipe Studio',
                            value: _studio,
                            icon: Icons.meeting_room_outlined,
                            items: [
                              for (final studio in Studio.values)
                                DropdownMenuItem(
                                  value: studio,
                                  child: Text(
                                    studio.label,
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _studio = value);
                              }
                            },
                          ),
                          const SizedBox(height: 13),
                          _TimeSelector(time: _time, onTap: _pickTime),
                          const SizedBox(height: 13),
                          FilledButton.icon(
                            onPressed: _add,
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Tambah Jam Tayang'),
                          ),
                        ],
                      )
                    else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          SizedBox(
                            width: 240,
                            child: AppDropdown<Studio>(
                              label: 'Tipe Studio',
                              value: _studio,
                              icon: Icons.meeting_room_outlined,
                              items: [
                                for (final studio in Studio.values)
                                  DropdownMenuItem(
                                    value: studio,
                                    child: Text(
                                      studio.label,
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                  ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _studio = value);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 180,
                            child: _TimeSelector(time: _time, onTap: _pickTime),
                          ),
                          const SizedBox(width: 12),
                          FilledButton.icon(
                            onPressed: _add,
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Tambah'),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 1000
                      ? 3
                      : constraints.maxWidth >= 640
                      ? 2
                      : 1;
                  const gap = 14.0;
                  final width =
                      (constraints.maxWidth - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final studio in Studio.values)
                        SizedBox(
                          width: width,
                          child: _StudioCard(
                            studio: studio,
                            times: schedules[studio.key] ?? const [],
                            price:
                                store.prices[studio.key] ?? studio.defaultPrice,
                            onRemove: (index, time) =>
                                _remove(studio, index, time),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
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
                        'Setiap studio wajib memiliki minimal satu jam tayang. '
                        'Jadwal diurutkan otomatis dari jam paling awal.',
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
          ),
        ),
      ),
    );
  }
}

class _TimeSelector extends StatelessWidget {
  const _TimeSelector({required this.time, required this.onTap});

  final TimeOfDay time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label =
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FieldLabel('Jam Tayang'),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.schedule_rounded,
                  size: 18,
                  color: AppColors.faint,
                ),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: AppColors.faint,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StudioCard extends StatelessWidget {
  const _StudioCard({
    required this.studio,
    required this.times,
    required this.price,
    required this.onRemove,
  });

  final Studio studio;
  final List<String> times;
  final int price;
  final void Function(int index, String time) onRemove;

  IconData get _icon => switch (studio) {
    Studio.reguler => Icons.chair_outlined,
    Studio.imax => Icons.aspect_ratio_rounded,
    Studio.premier => Icons.weekend_outlined,
  };

  Color get _accent => switch (studio) {
    Studio.reguler => AppColors.brand,
    Studio.imax => AppColors.gold,
    Studio.premier => const Color(0xFF0F766E),
  };

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(_icon, size: 18, color: _accent),
              ),
              const SizedBox(width: 10),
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
              StatusPill(
                label: '${times.length} jam',
                foreground: _accent,
                background: _accent.withValues(alpha: 0.10),
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (var i = 0; i < times.length; i++)
                _TimeChip(
                  time: times[i],
                  onRemove: () => onRemove(i, times[i]),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(Icons.sell_outlined, size: 13, color: AppColors.faint),
              const SizedBox(width: 5),
              Text(
                'Harga ${rupiah(price)}',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimeChip extends StatelessWidget {
  const _TimeChip({required this.time, required this.onRemove});

  final String time;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            time,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: onRemove,
            borderRadius: BorderRadius.circular(6),
            child: const Padding(
              padding: EdgeInsets.all(2),
              child: Icon(
                Icons.close_rounded,
                size: 14,
                color: AppColors.danger,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
