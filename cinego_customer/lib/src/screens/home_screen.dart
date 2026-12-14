import 'package:flutter/material.dart';

import '../models.dart';
import '../scope.dart';
import '../theme.dart';
import '../widgets/poster.dart';
import '../widgets/server_connect.dart';
import '../widgets/ui.dart';
import 'auth_screen.dart';
import 'movie_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onOpenTickets,
    required this.onOpenProfile,
  });

  final VoidCallback onOpenTickets;
  final VoidCallback onOpenProfile;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _search = TextEditingController();
  String _query = '';
  String _category = 'all';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Movie> _filtered(List<Movie> movies) {
    final q = _query.trim().toLowerCase();
    return movies.where((m) {
      final matchCat = _category == 'all' || m.status.key == _category;
      final matchQuery =
          q.isEmpty ||
          m.title.toLowerCase().contains(q) ||
          m.genres.any((g) => g.toLowerCase().contains(q));
      return matchCat && matchQuery;
    }).toList();
  }

  Future<void> _requireLogin({String? message}) async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AuthScreen(message: message)),
    );
    if (ok == true && mounted) {
      showAppSnack(context, 'Berhasil login.', success: true);
    }
  }

  void _openMovie(Movie movie) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => MovieDetailScreen(movieId: movie.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final movies = _filtered(store.movies);
    final featured = store.movies.isNotEmpty ? store.movies.first : null;

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Header(
                    onLogin: () => _requireLogin(),
                    onLogout: () {
                      StoreScope.read(context).logout();
                      showAppSnack(context, 'Anda telah logout.');
                    },
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _search,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Cari judul film atau genre...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _search.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                    ),
                  ),
                  if (!store.isAuthenticated) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.goldSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.lock_outline_rounded,
                            size: 17,
                            color: Color(0xFFB45309),
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Anda dapat melihat daftar & detail film. Login untuk memesan tiket.',
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFF92400E),
                                fontWeight: FontWeight.w600,
                                height: 1.4,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _requireLogin(),
                            child: const Text('Login'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (store.hasServerStatus && !store.serverOnline) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                      decoration: BoxDecoration(
                        color: AppColors.dangerSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.wifi_off_rounded,
                            size: 18,
                            color: AppColors.danger,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Belum terhubung ke aplikasi admin. Film dan '
                              'data terbaru belum tersinkron.',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.danger,
                                fontWeight: FontWeight.w600,
                                height: 1.4,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => showServerConnectDialog(context),
                            child: const Text('Hubungkan'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (featured != null) ...[
                    const SizedBox(height: 14),
                    _FeaturedBanner(
                      movie: featured,
                      onTap: () => _openMovie(featured),
                    ),
                  ],
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _CatChip(
                          label: 'Semua (${store.movies.length})',
                          selected: _category == 'all',
                          onTap: () => setState(() => _category = 'all'),
                        ),
                        _CatChip(
                          label: 'Sedang Tayang',
                          selected: _category == 'now',
                          onTap: () => setState(() => _category = 'now'),
                        ),
                        _CatChip(
                          label: 'Advance Sales',
                          selected: _category == 'presale',
                          onTap: () => setState(() => _category = 'presale'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Daftar Film Bioskop',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
          if (movies.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: AppCard(
                  child: EmptyState(
                    icon: Icons.movie_filter_outlined,
                    title: 'Film tidak ditemukan',
                    message: 'Coba kata kunci lain atau ubah kategori filter.',
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final movie = movies[index];
                  return _MovieGridCard(
                    movie: movie,
                    onTap: () => _openMovie(movie),
                  );
                }, childCount: movies.length),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 190,
                  childAspectRatio: 0.58,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onLogin, required this.onLogout});
  final VoidCallback onLogin;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final user = store.currentUser;
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.brand,
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.local_movies_rounded,
            color: Colors.white,
            size: 22,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'CineGo',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              Text(
                user != null ? 'Halo, ${user.name}' : 'Mode: Pengunjung',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.muted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        if (user != null)
          OutlinedButton(onPressed: onLogout, child: const Text('Logout'))
        else
          FilledButton(onPressed: onLogin, child: const Text('Login')),
      ],
    );
  }
}

class _FeaturedBanner extends StatelessWidget {
  const _FeaturedBanner({required this.movie, required this.onTap});
  final Movie movie;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Ink(
        height: 190,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: AppColors.ink,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Opacity(
                opacity: 0.55,
                child: PosterImage(url: movie.poster),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.92),
                    Colors.black.withValues(alpha: 0.1),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  StatusPill(
                    label: movie.badge.toUpperCase(),
                    foreground: AppColors.gold,
                    background: Colors.white.withValues(alpha: 0.1),
                    borderColor: Colors.white24,
                    dense: true,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    movie.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    movie.genres.join(' • '),
                    style: const TextStyle(
                      color: Color(0xFFD1D5DB),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CatChip extends StatelessWidget {
  const _CatChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: AppColors.brand,
        labelStyle: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : AppColors.muted,
        ),
        backgroundColor: Colors.white,
        side: BorderSide(color: selected ? AppColors.brand : AppColors.line),
        showCheckmark: false,
      ),
    );
  }
}

class _MovieGridCard extends StatelessWidget {
  const _MovieGridCard({required this.movie, required this.onTap});
  final Movie movie;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: Poster(
                    url: movie.poster,
                    radius: 16,
                    width: double.infinity,
                    height: double.infinity,
                  ),
                ),
                if (movie.status == MovieStatus.presale)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: StatusPill(
                      label: 'PRE-SALE',
                      dense: true,
                      foreground: const Color(0xFF92400E),
                      background: AppColors.goldSoft,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            movie.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              const Icon(Icons.star_rounded, size: 14, color: AppColors.gold),
              const SizedBox(width: 3),
              Text(
                movie.rating,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  movie.primaryGenre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.muted,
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
