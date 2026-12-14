import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../format.dart';
import '../../models.dart';
import '../../scope.dart';
import '../../seed.dart';
import '../../theme.dart';
import '../../widgets/poster.dart';
import '../../widgets/ui.dart';

class MoviesTab extends StatefulWidget {
  const MoviesTab({super.key});

  @override
  State<MoviesTab> createState() => _MoviesTabState();
}

class _MoviesTabState extends State<MoviesTab> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Movie> _filtered(List<Movie> movies) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return movies;
    return movies.where((movie) {
      return movie.title.toLowerCase().contains(q) ||
          movie.genres.any((g) => g.toLowerCase().contains(q)) ||
          movie.director.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _openForm([Movie? movie]) async {
    final saved = await showAppForm<bool>(
      context,
      title: movie == null ? 'Tambah Data Film' : 'Ubah Data Film',
      subtitle: movie == null
          ? 'Lengkapi informasi film yang akan tayang di bioskop.'
          : 'Perbarui informasi film yang sudah terdaftar.',
      icon: movie == null ? Icons.add_rounded : Icons.edit_outlined,
      builder: (dialogContext) => MovieFormSheet(movie: movie),
    );
    if (saved == true && mounted) {
      showAppSnack(
        context,
        movie == null
            ? 'Data film berhasil ditambahkan.'
            : 'Data film berhasil diperbarui.',
        success: true,
      );
    }
  }

  Future<void> _delete(Movie movie) async {
    final confirmed = await confirmAction(
      context,
      title: 'Hapus film ini?',
      message:
          '“${movie.title}” akan dihapus dari daftar film. Tindakan ini tidak dapat dibatalkan.',
    );
    if (!confirmed || !mounted) return;
    final deleted = StoreScope.read(context).deleteMovie(movie.id);
    if (!mounted) return;
    if (!deleted) {
      showAppSnack(
        context,
        'Minimal harus tersisa satu film dalam sistem.',
        error: true,
      );
      return;
    }
    showAppSnack(context, 'Film berhasil dihapus.', success: true);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final movies = _filtered(store.movies);
    final compact = isCompact(context);

    return SingleChildScrollView(
      padding: EdgeInsets.all(pageGutter(context)),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                title: 'Data Film',
                subtitle:
                    'Kelola katalog film, status tayang, dan informasi detail lainnya.',
                icon: Icons.movie_outlined,
                action: FilledButton.icon(
                  onPressed: () => _openForm(),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Tambah Film'),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SearchField(
                        controller: _searchController,
                        hint: 'Cari judul, genre, atau sutradara...',
                        onChanged: (value) => setState(() => _query = value),
                      ),
                    ),
                  ),
                  if (!compact) ...[
                    const SizedBox(width: 12),
                    StatusPill(
                      label: '${store.movies.length} film terdaftar',
                      foreground: AppColors.muted,
                      background: AppColors.surface,
                      borderColor: AppColors.line,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              if (store.movies.isEmpty)
                AppCard(
                  child: EmptyState(
                    icon: Icons.movie_outlined,
                    title: 'Belum ada film terdaftar',
                    message:
                        'Tambahkan film pertama agar jadwal tayang dan penjualan tiket dapat berjalan.',
                    action: FilledButton.icon(
                      onPressed: () => _openForm(),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Tambah Film'),
                    ),
                  ),
                )
              else if (movies.isEmpty)
                AppCard(
                  child: EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'Film tidak ditemukan',
                    message:
                        'Tidak ada film yang cocok dengan kata kunci “${_query.trim()}”.',
                    action: OutlinedButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                      child: const Text('Reset Pencarian'),
                    ),
                  ),
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 1160
                        ? 3
                        : constraints.maxWidth >= 780
                        ? 2
                        : 1;
                    const gap = 14.0;
                    final itemWidth =
                        (constraints.maxWidth - gap * (columns - 1)) / columns;
                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        for (final movie in movies)
                          SizedBox(
                            width: itemWidth,
                            child: MovieCard(
                              movie: movie,
                              onEdit: () => _openForm(movie),
                              onDelete: () => _delete(movie),
                            ),
                          ),
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class MovieCard extends StatelessWidget {
  const MovieCard({
    super.key,
    required this.movie,
    required this.onEdit,
    required this.onDelete,
  });

  final Movie movie;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isPresale = movie.status == MovieStatus.presale;

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Poster(url: movie.poster, width: 84, height: 126),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(
                      child: StatusPill(
                        label: movie.badge,
                        dense: true,
                        foreground: isPresale
                            ? const Color(0xFF92400E)
                            : AppColors.success,
                        background: isPresale
                            ? AppColors.goldSoft
                            : AppColors.successSoft,
                      ),
                    ),
                    const Spacer(),
                    _CardAction(
                      icon: Icons.edit_outlined,
                      tooltip: 'Ubah film',
                      onTap: onEdit,
                    ),
                    const SizedBox(width: 2),
                    _CardAction(
                      icon: Icons.delete_outline_rounded,
                      tooltip: 'Hapus film',
                      color: AppColors.danger,
                      onTap: onDelete,
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  movie.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 13,
                      color: AppColors.gold,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      movie.rating,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const _Dot(),
                    Text(
                      movie.duration,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const _Dot(),
                    Flexible(
                      child: Text(
                        movie.primaryGenre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.muted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  movie.synopsis,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.muted,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.event_outlined,
                      size: 12,
                      color: AppColors.faint,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Rilis ${movie.release}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.faint,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 6),
      child: Text('•', style: TextStyle(fontSize: 9, color: AppColors.faint)),
    );
  }
}

class _CardAction extends StatelessWidget {
  const _CardAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: (color ?? AppColors.muted).withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 15, color: color ?? AppColors.muted),
        ),
      ),
    );
  }
}

class MovieFormSheet extends StatefulWidget {
  const MovieFormSheet({super.key, this.movie});

  final Movie? movie;

  @override
  State<MovieFormSheet> createState() => _MovieFormSheetState();
}

class _MovieFormSheetState extends State<MovieFormSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _title;
  late final TextEditingController _release;
  late final TextEditingController _rating;
  late final TextEditingController _duration;
  late final TextEditingController _genres;
  late final TextEditingController _director;
  late final TextEditingController _cast;
  late final TextEditingController _poster;
  late final TextEditingController _synopsis;

  MovieStatus _status = MovieStatus.now;
  bool _pickingPoster = false;
  final _gallery = ImagePicker();

  @override
  void initState() {
    super.initState();
    final movie = widget.movie;
    _title = TextEditingController(text: movie?.title ?? '');
    _release = TextEditingController(text: movie?.release ?? '26 Nov 2026');
    _rating = TextEditingController(text: movie?.rating ?? '8.5');
    _duration = TextEditingController(text: movie?.duration ?? '2j 05m');
    _genres = TextEditingController(text: movie?.genres.join(', ') ?? '');
    _director = TextEditingController(text: movie?.director ?? '');
    _cast = TextEditingController(text: movie?.castMembers ?? '');
    _poster = TextEditingController(text: movie?.poster ?? '');
    _synopsis = TextEditingController(text: movie?.synopsis ?? '');
    _status = movie?.status ?? MovieStatus.now;
  }

  @override
  void dispose() {
    for (final controller in [
      _title,
      _release,
      _rating,
      _duration,
      _genres,
      _director,
      _cast,
      _poster,
      _synopsis,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) return 'Wajib diisi';
    return null;
  }

  DateTime _initialReleaseDate() {
    final parts = _release.text.trim().split(RegExp(r'\s+'));
    if (parts.length == 3) {
      final day = int.tryParse(parts[0]);
      final year = int.tryParse(parts[2]);
      const months = [
        'jan', 'feb', 'mar', 'apr', 'mei', 'jun', //
        'jul', 'agu', 'sep', 'okt', 'nov', 'des',
      ];
      final monthIndex = months.indexOf(parts[1].toLowerCase());
      if (day != null && year != null && monthIndex >= 0) {
        return DateTime(year, monthIndex + 1, day);
      }
    }
    return DateTime(2026, 11, 26);
  }

  Future<void> _pickReleaseDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _initialReleaseDate(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      helpText: 'Pilih tanggal rilis',
      fieldLabelText: 'Tanggal rilis',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          datePickerTheme: const DatePickerThemeData(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
          ),
        ),
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        ),
      ),
    );
    if (picked != null) {
      setState(() => _release.text = formatDateId(picked));
    }
  }

  /// Lets the admin pick a poster straight from the phone gallery. The image is
  /// downscaled and embedded as a data URI so the customer app can render it
  /// without needing an internet connection to the original file.
  Future<void> _pickPoster() async {
    if (_pickingPoster) return;
    setState(() => _pickingPoster = true);
    try {
      final image = await _gallery.pickImage(
        source: ImageSource.gallery,
        maxWidth: 900,
        maxHeight: 1350,
        imageQuality: 75,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (bytes.isEmpty) return;
      final name = image.name.toLowerCase();
      final mime = name.endsWith('.png')
          ? 'image/png'
          : name.endsWith('.webp')
          ? 'image/webp'
          : 'image/jpeg';
      final dataUri = 'data:$mime;base64,${base64Encode(bytes)}';
      if (!mounted) return;
      setState(() => _poster.text = dataUri);
    } catch (error) {
      if (!mounted) return;
      showAppSnack(context, 'Gagal membuka galeri: $error', error: true);
    } finally {
      if (mounted) setState(() => _pickingPoster = false);
    }
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final synopsis = _synopsis.text.trim();
    final movie = Movie(
      id: widget.movie?.id ?? DateTime.now().millisecondsSinceEpoch,
      status: _status,
      release: _release.text.trim(),
      title: _title.text.trim(),
      rating: _rating.text.trim(),
      duration: _duration.text.trim(),
      genres: _genres.text
          .split(',')
          .map((genre) => genre.trim())
          .where((genre) => genre.isNotEmpty)
          .toList(),
      director: _director.text.trim(),
      castMembers: _cast.text.trim(),
      synopsis: synopsis,
      poster: _poster.text.trim().isEmpty
          ? SeedData.fallbackPoster
          : _poster.text.trim(),
    );

    StoreScope.read(context).saveMovie(movie);
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            label: 'Judul Film',
            controller: _title,
            hint: 'Contoh: Godzilla Minus Zero',
            icon: Icons.movie_outlined,
            validator: _required,
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 13),
          _TwoUp(
            left: AppDropdown<MovieStatus>(
              label: 'Status Tayang',
              value: _status,
              icon: Icons.play_circle_outline_rounded,
              items: [
                for (final status in MovieStatus.values)
                  DropdownMenuItem(
                    value: status,
                    child: Text(
                      status.label,
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _status = value);
              },
            ),
            right: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FieldLabel('Tanggal Rilis', required: true),
                TextFormField(
                  controller: _release,
                  readOnly: true,
                  onTap: _pickReleaseDate,
                  validator: _required,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.event_outlined, size: 18),
                    suffixIcon: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 13),
          _TwoUp(
            left: AppTextField(
              label: 'Rating',
              controller: _rating,
              hint: '8.5',
              icon: Icons.star_outline_rounded,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: _required,
            ),
            right: AppTextField(
              label: 'Durasi',
              controller: _duration,
              hint: '2j 05m',
              icon: Icons.timelapse_rounded,
              validator: _required,
              textCapitalization: TextCapitalization.none,
            ),
          ),
          const SizedBox(height: 13),
          AppTextField(
            label: 'Genre',
            controller: _genres,
            hint: 'Action, Adventure, Sci-Fi',
            icon: Icons.theater_comedy_outlined,
            validator: _required,
            helperText: 'Pisahkan beberapa genre dengan tanda koma.',
          ),
          const SizedBox(height: 13),
          AppTextField(
            label: 'Sutradara',
            controller: _director,
            hint: 'Nama sutradara',
            icon: Icons.videocam_outlined,
            validator: _required,
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 13),
          AppTextField(
            label: 'Pemain',
            controller: _cast,
            hint: 'Nama pemeran, pisahkan dengan koma',
            icon: Icons.people_outline_rounded,
            validator: _required,
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 13),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                label: 'Poster Film',
                controller: _poster,
                hint: 'https://... atau unggah dari galeri',
                icon: Icons.image_outlined,
                keyboardType: TextInputType.url,
                helperText:
                    'Tempel URL poster, atau unggah gambar dari galeri HP. '
                    'Kosongkan untuk memakai poster bawaan.',
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Poster(url: _poster.text, width: 48, height: 70, radius: 9),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickingPoster ? null : _pickPoster,
                      icon: _pickingPoster
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.photo_library_outlined, size: 18),
                      label: Text(
                        _pickingPoster
                            ? 'Membuka galeri...'
                            : 'Upload dari Galeri',
                      ),
                    ),
                  ),
                  if (_poster.text.trim().isNotEmpty) ...[
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () => setState(() => _poster.clear()),
                      tooltip: 'Hapus poster',
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 13),
          AppTextField(
            label: 'Sinopsis',
            controller: _synopsis,
            hint: 'Ringkasan cerita film...',
            validator: _required,
            maxLines: 4,
            minLines: 3,
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save_outlined, size: 17),
                  label: Text(
                    widget.movie == null ? 'Simpan Film' : 'Simpan Perubahan',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TwoUp extends StatelessWidget {
  const _TwoUp({required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 420) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [left, const SizedBox(height: 13), right],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: left),
            const SizedBox(width: 12),
            Expanded(child: right),
          ],
        );
      },
    );
  }
}
