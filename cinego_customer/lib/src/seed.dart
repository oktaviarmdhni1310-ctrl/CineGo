import 'models.dart';

/// Demo dataset shipped with the app, matching the original CineGo admin panel.
abstract final class SeedData {
  static const fallbackPoster = 'assets/posters/hunger_games.png';

  static List<Movie> movies() => [
    Movie(
      id: 0,
      status: MovieStatus.now,
      release: '18 Nov 2026',
      title: 'The Hunger Games: Sunrise on the Reaping',
      rating: '8.7',
      duration: '2j 22m',
      genres: const ['Action', 'Adventure', 'Sci-Fi'],
      director: 'Francis Lawrence',
      castMembers: 'Joseph Zada, Mckenna Grace, Jesse Plemons, Ralph Fiennes',
      synopsis:
          'Berlatar 24 tahun sebelum kisah Katniss Everdeen, mengisahkan pagi hari pengundian peserta Hunger Games ke-50 yang diikuti Haymitch Abernathy dari Distrik 12.',
      poster:
          'https://upload.wikimedia.org/wikipedia/en/d/da/The_Hunger_Games_-_Sunrise_on_the_Reaping_poster.jpg',
    ),
    Movie(
      id: 1,
      status: MovieStatus.now,
      release: '4 Nov 2026',
      title: 'Godzilla Minus Zero',
      rating: '8.6',
      duration: '2j 15m',
      genres: const ['Action', 'Sci-Fi', 'Monster'],
      director: 'Takashi Yamazaki',
      castMembers: 'Ryunosuke Kamiki, Minami Hamabe, Yuki Yamada',
      synopsis:
          'Dua tahun setelah kehancuran pascaperang, masyarakat Jepang yang baru mulai memulihkan kehidupan kembali dihadapkan pada kemunculan ancaman Godzilla.',
      poster:
          'https://upload.wikimedia.org/wikipedia/en/0/09/Godzilla_Minus_Zero_poster.jpg',
    ),
    Movie(
      id: 2,
      status: MovieStatus.now,
      release: '20 Nov 2026',
      title: 'Blue Lock',
      rating: '8.4',
      duration: '1j 58m',
      genres: const ['Anime', 'Sports', 'Action'],
      director: 'Tetsuaki Watanabe',
      castMembers: 'Kazuki Ura, Tasuku Kaito, Yuki Ono',
      synopsis:
          '300 penyerang muda terbaik Jepang dikumpulkan dalam fasilitas pelatihan rahasia Blue Lock untuk melahirkan satu striker terhebat di dunia.',
      poster:
          'https://upload.wikimedia.org/wikipedia/en/c/c6/Blue_Lock_manga_volume_1.png',
    ),
    Movie(
      id: 3,
      status: MovieStatus.now,
      release: '12 Nov 2026',
      title: 'Seporsi Mie Ayam Sebelum Mati',
      rating: '8.5',
      duration: '1j 52m',
      genres: const ['Drama', 'Comedy'],
      director: 'Angga Dwimas Sasongko',
      castMembers: 'Benedictus Siregar, Chicco Kurniawan, Tika Panggabean',
      synopsis:
          'Ale memesan semangkuk mi ayam favorit untuk terakhir kali—namun justru dipertemukan dengan orang-orang asing yang mengubah pandangan hidupnya.',
      poster:
          'https://www.impawards.com/intl/indonesia/2026/posters/seporsi_mie_ayam_sebelum_mati.jpg',
    ),
    Movie(
      id: 4,
      status: MovieStatus.presale,
      release: '26 Nov 2026',
      title: 'Pulang Kampung',
      rating: '8.3',
      duration: '1j 54m',
      genres: const ['Drama', 'Romance', 'Musical'],
      director: 'Bene Dion Rajagukguk',
      castMembers: 'Axelo Nababan, Vanessa Simorangkir',
      synopsis:
          'Daniel pulang ke kawasan Danau Toba untuk mengenal akar budayanya dan justru jatuh hati pada tanah leluhur beserta sepupunya, Uli.',
      poster:
          'https://www.impawards.com/intl/indonesia/2026/posters/pulang_kampung.jpg',
    ),
    Movie(
      id: 5,
      status: MovieStatus.presale,
      release: '26 Nov 2026',
      title: 'Sumpah Darah',
      rating: '7.8',
      duration: '1j 42m',
      genres: const ['Horror', 'Mystery'],
      director: 'Kimo Stamboel',
      castMembers: 'Asmara Abigail, Dwi Sasono',
      synopsis:
          'Kepindahan Mara ke vila terpencil milik keluarga suaminya perlahan membuka rahasia perjanjian darah mengerikan.',
      poster:
          'https://a.ltrbxd.com/resized/film-poster/1/1/7/5/5/8/3/1175583-sumpah-darah-0-600-0-900-crop.jpg?v=9b29abc8c9',
    ),
  ];

  static List<Customer> customers() => [
    Customer(
      id: 1,
      name: 'Febrian',
      email: 'febrian@cinego.id',
      phone: '081234567890',
      password: '123456',
    ),
    Customer(
      id: 2,
      name: 'Nisa Puspita Sari',
      email: 'nisa@cinego.id',
      phone: '085211223344',
      password: '123456',
    ),
    Customer(
      id: 3,
      name: 'Setiandi',
      email: 'setiandi@cinego.id',
      phone: '081399887766',
      password: '123456',
    ),
  ];

  static const Map<String, List<String>> defaultSchedules = {
    'reguler': ['12:15', '14:45', '17:15', '19:45'],
    'imax': ['15:30', '20:30'],
    'premier': ['13:30', '18:30'],
  };

  static const Map<String, int> defaultPrices = {
    'reguler': 60000,
    'imax': 85000,
    'premier': 120000,
  };

  static Map<String, List<String>> schedules() => {
    for (final e in defaultSchedules.entries) e.key: List<String>.from(e.value),
  };

  static Map<String, int> prices() => Map<String, int>.from(defaultPrices);

  static const List<String> occupiedSeats = [
    'B4',
    'B5',
    'C7',
    'D3',
    'D4',
    'E8',
    'F5',
    'F6',
    'G2',
    'H9',
  ];

  static List<Ticket> tickets() {
    final movies = SeedData.movies();
    return [
      Ticket(
        code: 'CGV202611251930',
        customerId: 1,
        customerName: 'Febrian',
        title: movies[1].title,
        poster: movies[1].poster,
        datetime: '25 Nov 2026 • 19:30',
        format: 'IMAX 2D',
        seats: const ['E5', 'E6'],
        method: 'GoPay',
        total: 170000,
        status: 'done',
      ),
      Ticket(
        code: 'CGV202611261500',
        customerId: 2,
        customerName: 'Nisa Puspita Sari',
        title: movies[2].title,
        poster: movies[2].poster,
        datetime: '26 Nov 2026 • 15:00',
        format: 'Reguler 2D',
        seats: const ['D4', 'D5'],
        method: 'QRIS',
        total: 120000,
        status: 'active',
      ),
      Ticket(
        code: 'CGV202611262030',
        customerId: 3,
        customerName: 'Setiandi',
        title: movies[0].title,
        poster: movies[0].poster,
        datetime: '26 Nov 2026 • 20:30',
        format: 'Velvet / Premier',
        seats: const ['F3'],
        method: 'BCA Virtual Account',
        total: 120000,
        status: 'active',
      ),
    ];
  }
}
