import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'seed.dart';
import 'ticket_codec.dart';

enum TicketVerdict { valid, alreadyUsed, notFound }

class ValidationResult {
  const ValidationResult({
    required this.verdict,
    required this.code,
    this.ticket,
  });

  final TicketVerdict verdict;
  final String code;
  final Ticket? ticket;

  bool get isSuccess => verdict == TicketVerdict.valid;
}

/// Single source of truth for the admin panel. Data is kept in memory and
/// mirrored to [SharedPreferences] so it survives app restarts on Android and
/// Windows alike.
class AppStore extends ChangeNotifier {
  AppStore._(this._prefs);

  static Future<AppStore> load() async {
    final prefs = await SharedPreferences.getInstance();
    final store = AppStore._(prefs);
    store._hydrate();
    return store;
  }

  static const demoUsername = 'admin';
  static const demoPassword = 'admin123';

  static const _kAuth = 'uc_auth';
  static const _kMovies = 'uc_movies';
  static const _kCustomers = 'uc_customers';
  static const _kSchedules = 'uc_schedules';
  static const _kPrices = 'uc_prices';
  static const _kTickets = 'uc_tickets';
  static const _kPosterRevision = 'uc_admin_poster_revision';
  static const _posterRevision = 3;

  final SharedPreferences _prefs;

  late List<Movie> _movies;
  late List<Customer> _customers;
  late Map<String, List<String>> _schedules;
  late Map<String, int> _prices;
  late List<Ticket> _tickets;
  bool _isAuthenticated = false;

  bool _serverRunning = false;
  List<String> _serverUrls = const [];
  String? _serverError;

  bool get isAuthenticated => _isAuthenticated;
  bool get serverRunning => _serverRunning;
  List<String> get serverUrls => List.unmodifiable(_serverUrls);
  String? get serverError => _serverError;

  List<Movie> get movies => List.unmodifiable(_movies);
  List<Customer> get customers => List.unmodifiable(_customers);
  Map<String, List<String>> get schedules => {
    for (final entry in _schedules.entries)
      entry.key: List.unmodifiable(entry.value),
  };
  Map<String, int> get prices => Map.unmodifiable(_prices);
  List<Ticket> get tickets => List.unmodifiable(_tickets);

  int get totalRevenue => _tickets.fold(0, (sum, t) => sum + t.total);

  int get totalSeats => _tickets.fold(0, (sum, t) => sum + t.seats.length);

  int get totalTransactions => _tickets.length;

  int get validatedCount => _tickets.where((t) => t.isValidated).length;

  double get averageTicketValue =>
      _tickets.isEmpty ? 0 : totalRevenue / _tickets.length;

  void _hydrate() {
    _isAuthenticated = _prefs.getBool(_kAuth) ?? false;
    _movies = _decodeList(_kMovies, Movie.fromJson, SeedData.movies);
    _migrateOnlinePosters();
    _customers = _decodeList(
      _kCustomers,
      Customer.fromJson,
      SeedData.customers,
    );
    _tickets = _decodeList(_kTickets, Ticket.fromJson, SeedData.tickets);
    _schedules = _decodeSchedules();
    _prices = _decodePrices();
  }

  void setServerStatus({
    required bool running,
    List<String>? urls,
    String? error,
  }) {
    _serverRunning = running;
    if (urls != null) _serverUrls = List<String>.from(urls);
    _serverError = error;
    notifyListeners();
  }

  /// Replaces old placeholder artwork with real movie posters once per
  /// revision. Posters uploaded from the gallery are kept as-is.
  void _migrateOnlinePosters() {
    final revision = _prefs.getInt(_kPosterRevision) ?? 0;
    if (revision >= _posterRevision) return;

    final seeded = {
      for (final movie in SeedData.movies()) movie.id: movie.poster,
    };
    var changed = false;
    for (final movie in _movies) {
      final poster = seeded[movie.id];
      if (poster == null) continue;
      if (movie.poster == poster || movie.poster.startsWith('data:image')) {
        continue;
      }
      movie.poster = poster;
      changed = true;
    }
    _prefs.setInt(_kPosterRevision, _posterRevision);
    if (changed) _writeMovies();
  }

  List<T> _decodeList<T>(
    String key,
    T Function(Map<String, dynamic>) fromJson,
    List<T> Function() fallback,
  ) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) {
      final seed = fallback();
      _prefs.setString(
        key,
        jsonEncode(seed.map((item) => (item as dynamic).toJson()).toList()),
      );
      return seed;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return fallback();
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(fromJson)
          .toList(growable: true);
    } catch (_) {
      return fallback();
    }
  }

  Map<String, List<String>> _decodeSchedules() {
    final raw = _prefs.getString(_kSchedules);
    final seed = SeedData.schedules();
    if (raw == null || raw.isEmpty) {
      _writeSchedules(seed);
      return seed;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return seed;
      final result = <String, List<String>>{};
      for (final studio in Studio.values) {
        final value = decoded[studio.key];
        result[studio.key] = value is List
            ? value.map((e) => e.toString()).toList()
            : <String>[];
        if (result[studio.key]!.isEmpty) {
          result[studio.key] = [...?seed[studio.key]];
        }
      }
      return result;
    } catch (_) {
      return seed;
    }
  }

  Map<String, int> _decodePrices() {
    final raw = _prefs.getString(_kPrices);
    final seed = SeedData.prices();
    if (raw == null || raw.isEmpty) {
      _writePrices(seed);
      return seed;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return seed;
      return {
        for (final studio in Studio.values)
          studio.key:
              (decoded[studio.key] as num?)?.toInt() ?? studio.defaultPrice,
      };
    } catch (_) {
      return seed;
    }
  }

  // ---------------------------------------------------------------- session

  bool login(String username, String password) {
    final isValid =
        username.trim().toLowerCase() == demoUsername &&
        password == demoPassword;
    if (!isValid) return false;
    _isAuthenticated = true;
    _prefs.setBool(_kAuth, true);
    notifyListeners();
    return true;
  }

  void logout() {
    _isAuthenticated = false;
    _prefs.setBool(_kAuth, false);
    notifyListeners();
  }

  // ----------------------------------------------------------------- movies

  void saveMovie(Movie movie) {
    final index = _movies.indexWhere((m) => m.id == movie.id);
    if (index >= 0) {
      _movies[index] = movie;
    } else {
      _movies.insert(0, movie);
    }
    _writeMovies();
    notifyListeners();
  }

  bool deleteMovie(int id) {
    if (_movies.length <= 1) return false;
    _movies.removeWhere((m) => m.id == id);
    _writeMovies();
    notifyListeners();
    return true;
  }

  // -------------------------------------------------------------- schedules

  bool addSchedule(Studio studio, String time) {
    final list = _schedules[studio.key] ?? <String>[];
    if (list.contains(time)) return false;
    list
      ..add(time)
      ..sort();
    _schedules[studio.key] = list;
    _writeSchedules(_schedules);
    notifyListeners();
    return true;
  }

  bool removeSchedule(Studio studio, int index) {
    final list = _schedules[studio.key] ?? <String>[];
    if (list.length <= 1 || index < 0 || index >= list.length) return false;
    list.removeAt(index);
    _writeSchedules(_schedules);
    notifyListeners();
    return true;
  }

  // ----------------------------------------------------------------- prices

  void savePrices(Map<String, int> prices) {
    _prices = {
      for (final studio in Studio.values)
        studio.key: prices[studio.key] ?? studio.defaultPrice,
    };
    _writePrices(_prices);
    notifyListeners();
  }

  // -------------------------------------------------------------- customers

  void saveCustomer(Customer customer) {
    final index = _customers.indexWhere((c) => c.id == customer.id);
    if (index >= 0) {
      _customers[index] = customer;
    } else {
      _customers.add(customer);
    }
    _writeCustomers();
    notifyListeners();
  }

  /// Adds a customer registered in the customer app, or refreshes an existing
  /// one. Matching by e-mail/phone as well as id avoids duplicates when the two
  /// apps have different local id counters.
  Customer importExternalCustomer(Customer customer) {
    final email = customer.email.trim().toLowerCase();
    final phone = customer.phone.trim();
    var index = _customers.indexWhere((c) => c.id == customer.id);
    if (index < 0) {
      index = _customers.indexWhere(
        (c) => c.email.trim().toLowerCase() == email,
      );
    }
    if (index < 0) {
      index = _customers.indexWhere((c) => c.phone.trim() == phone);
    }

    if (index >= 0) {
      // Keep the admin-side id so existing tickets still point to the same
      // customer when the match was made by e-mail or phone.
      customer.id = _customers[index].id;
      _customers[index] = customer;
    } else {
      _customers.add(customer);
      index = _customers.length - 1;
    }
    _writeCustomers();
    notifyListeners();
    return _customers[index];
  }

  bool deleteCustomer(int id) {
    if (_customers.length <= 1) return false;
    _customers.removeWhere((c) => c.id == id);
    _writeCustomers();
    notifyListeners();
    return true;
  }

  // ---------------------------------------------------------------- tickets

  Ticket? ticketByCode(String rawCode) {
    final code = _normalize(rawCode);
    for (final ticket in _tickets) {
      if (_normalize(ticket.code) == code) return ticket;
    }
    return null;
  }

  ValidationResult validateTicket(String rawCode) {
    // The QR code may contain a signed ticket payload (customer app) or just a
    // plain ticket code (barcode gun/manual input). Both are supported.
    final payload = TicketCodec.decode(rawCode);
    final code = _normalize(payload?.code ?? rawCode);
    if (code.isEmpty) {
      return ValidationResult(verdict: TicketVerdict.notFound, code: code);
    }

    var ticket = ticketByCode(code);
    if (ticket == null && payload != null) {
      // The customer app has never pushed this ticket to the admin app (for
      // example because the server was offline), but the QR is authentic.
      // Import it first, then validate it exactly once.
      ticket = importExternalTicket(payload);
    }
    if (ticket == null) {
      return ValidationResult(verdict: TicketVerdict.notFound, code: code);
    }
    if (ticket.isValidated) {
      return ValidationResult(
        verdict: TicketVerdict.alreadyUsed,
        code: code,
        ticket: ticket,
      );
    }
    ticket.status = 'done';
    _writeTickets();
    notifyListeners();
    return ValidationResult(
      verdict: TicketVerdict.valid,
      code: code,
      ticket: ticket,
    );
  }

  /// Adds a ticket sent by the customer app, or refreshes an existing one.
  /// Tickets that are already used stay used so a QR code can never be
  /// "reactivated" by sending it again.
  Ticket importExternalTicket(Ticket ticket) {
    final code = _normalize(ticket.code);
    final index = _tickets.indexWhere((t) => _normalize(t.code) == code);
    if (index >= 0) {
      final existing = _tickets[index];
      if (existing.isValidated) return existing;
      if (ticket.poster.isEmpty) ticket.poster = existing.poster;
      ticket.status = 'active';
      _tickets[index] = ticket;
      _writeTickets();
      notifyListeners();
      return ticket;
    }

    ticket.status = 'active';
    _tickets.insert(0, ticket);
    _writeTickets();
    notifyListeners();
    return ticket;
  }

  /// Ticket codes are matched case-insensitively and ignoring separators, so a
  /// barcode gun that adds spaces, dashes or a newline still finds the ticket.
  String _normalize(String value) =>
      value.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

  // ------------------------------------------------------------------ writes

  void _writeMovies() => _prefs.setString(
    _kMovies,
    jsonEncode(_movies.map((m) => m.toJson()).toList()),
  );

  void _writeCustomers() => _prefs.setString(
    _kCustomers,
    jsonEncode(_customers.map((c) => c.toJson()).toList()),
  );

  void _writeTickets() => _prefs.setString(
    _kTickets,
    jsonEncode(_tickets.map((t) => t.toJson()).toList()),
  );

  void _writeSchedules(Map<String, List<String>> value) =>
      _prefs.setString(_kSchedules, jsonEncode(value));

  void _writePrices(Map<String, int> value) =>
      _prefs.setString(_kPrices, jsonEncode(value));
}
