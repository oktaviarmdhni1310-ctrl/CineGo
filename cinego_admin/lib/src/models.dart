/// Domain models for the CineGo back-office application.
library;

enum MovieStatus {
  now('now', 'Sedang Tayang'),
  presale('presale', 'Advance Sales');

  const MovieStatus(this.key, this.label);

  final String key;
  final String label;

  static MovieStatus fromKey(String? key) {
    return key == 'presale' ? MovieStatus.presale : MovieStatus.now;
  }
}

enum Studio {
  reguler('reguler', 'Reguler 2D', 'Studio standar', 60000),
  imax('imax', 'IMAX 2D', 'Layar raksasa & audio premium', 85000),
  premier('premier', 'Velvet / Premier', 'Kursi recliner privat', 120000);

  const Studio(this.key, this.label, this.tagline, this.defaultPrice);

  final String key;
  final String label;
  final String tagline;
  final int defaultPrice;

  static Studio fromKey(String? key) {
    return Studio.values.firstWhere(
      (s) => s.key == key,
      orElse: () => Studio.reguler,
    );
  }
}

class Movie {
  Movie({
    required this.id,
    required this.status,
    required this.release,
    required this.title,
    required this.rating,
    required this.duration,
    required this.genres,
    required this.director,
    required this.castMembers,
    required this.synopsis,
    required this.poster,
  });

  int id;
  MovieStatus status;
  String release;
  String title;
  String rating;
  String duration;
  List<String> genres;
  String director;
  String castMembers;
  String synopsis;
  String poster;

  /// Short chip label, mirrors the label used in the original admin panel.
  String get badge {
    if (status == MovieStatus.now) return 'Sedang Tayang';
    final parts = release.trim().split(RegExp(r'\s+'));
    final shortDate = parts.take(2).join(' ');
    return shortDate.isEmpty ? 'Advance Sales' : 'Advance Sales • $shortDate';
  }

  String get primaryGenre => genres.isEmpty ? 'Film' : genres.first;

  Map<String, dynamic> toJson() => {
    'id': id,
    'status': status.key,
    'release': release,
    'title': title,
    'rating': rating,
    'duration': duration,
    'genres': genres,
    'director': director,
    'cast': castMembers,
    'synopsis': synopsis,
    'poster': poster,
  };

  factory Movie.fromJson(Map<String, dynamic> json) {
    final rawGenres = json['genres'];
    return Movie(
      id:
          (json['id'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
      status: MovieStatus.fromKey(json['status'] as String?),
      release: (json['release'] as String?) ?? '-',
      title: (json['title'] as String?) ?? 'Tanpa Judul',
      rating: (json['rating'] as String?) ?? '-',
      duration: (json['duration'] as String?) ?? '-',
      genres: rawGenres is List
          ? rawGenres.map((e) => e.toString()).toList()
          : const [],
      director: (json['director'] as String?) ?? '-',
      castMembers: (json['cast'] as String?) ?? '-',
      synopsis: (json['synopsis'] as String?) ?? '-',
      poster: (json['poster'] as String?) ?? '',
    );
  }
}

class Customer {
  Customer({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.password,
  });

  int id;
  String name;
  String email;
  String phone;
  String password;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'password': password,
  };

  factory Customer.fromJson(Map<String, dynamic> json) => Customer(
    id: (json['id'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
    name: (json['name'] as String?) ?? 'Pelanggan',
    email: (json['email'] as String?) ?? '-',
    phone: (json['phone'] as String?) ?? '-',
    password: (json['password'] as String?) ?? '123456',
  );
}

class Ticket {
  Ticket({
    required this.code,
    required this.customerId,
    required this.customerName,
    required this.title,
    required this.poster,
    required this.datetime,
    required this.format,
    required this.seats,
    required this.method,
    required this.total,
    required this.status,
  });

  String code;
  int customerId;
  String customerName;
  String title;
  String poster;
  String datetime;
  String format;
  List<String> seats;
  String method;
  int total;

  /// `active` = belum divalidasi, `done` = sudah masuk studio.
  String status;

  bool get isValidated => status == 'done';

  String get seatLabel => seats.join(', ');

  Map<String, dynamic> toJson() => {
    'code': code,
    'customerId': customerId,
    'customerName': customerName,
    'title': title,
    'poster': poster,
    'datetime': datetime,
    'format': format,
    'seats': seats,
    'method': method,
    'total': total,
    'status': status,
  };

  factory Ticket.fromJson(Map<String, dynamic> json) {
    final rawSeats = json['seats'];
    return Ticket(
      code: (json['code'] as String?) ?? '',
      customerId: (json['customerId'] as num?)?.toInt() ?? 0,
      customerName: (json['customerName'] as String?) ?? '-',
      title: (json['title'] as String?) ?? '-',
      poster: (json['poster'] as String?) ?? '',
      datetime: (json['datetime'] as String?) ?? '-',
      format: (json['format'] as String?) ?? '-',
      seats: rawSeats is List
          ? rawSeats.map((e) => e.toString()).toList()
          : const [],
      method: (json['method'] as String?) ?? '-',
      total: (json['total'] as num?)?.toInt() ?? 0,
      status: (json['status'] as String?) ?? 'active',
    );
  }
}
