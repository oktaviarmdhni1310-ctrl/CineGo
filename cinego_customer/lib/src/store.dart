import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'models.dart';
import 'seed.dart';

class CustomerStore extends ChangeNotifier {
  CustomerStore._(this._prefs);

  static const _kMovies = 'uc_movies';
  static const _kCustomers = 'uc_customers';
  static const _kSchedules = 'uc_schedules';
  static const _kPrices = 'uc_prices';
  static const _kTickets = 'uc_tickets';
  static const _kOccupied = 'uc_occupied';
  static const _kSession = 'uc_customer_session';
  static const _kApiBase = 'uc_api_base';
  static const _kPosterRevision = 'uc_poster_revision';
  static const _posterRevision = 3;

  final SharedPreferences _prefs;

  List<Movie> _movies = [];
  List<Customer> _customers = [];
  Map<String, List<String>> _schedules = {};
  Map<String, int> _prices = {};
  List<Ticket> _tickets = [];
  List<String> _occupiedSeats = [];
  int? _sessionCustomerId;
  String _apiBase = CineGoApi.defaultBaseUrl();
  bool _refreshing = false;
  DateTime? _lastDiscoveryAttempt;
  DateTime? _lastMoviesFetch;
  bool _needsTicketPush = true;
  bool _needsCustomerPush = true;
  bool? _serverOnline;
  DateTime? _lastScan;

  List<Movie> get movies => List.unmodifiable(_movies);
  List<Customer> get customers => List.unmodifiable(_customers);
  List<Ticket> get tickets => List.unmodifiable(_tickets);
  List<String> get occupiedSeats => List.unmodifiable(_occupiedSeats);
  String get apiBaseUrl => _apiBase;
  bool get serverOnline => _serverOnline ?? false;
  bool get hasServerStatus => _serverOnline != null;
  CineGoApi get api => CineGoApi(baseUrl: _apiBase);

  Customer? get currentUser {
    final id = _sessionCustomerId;
    if (id == null) return null;
    for (final c in _customers) {
      if (c.id == id) return c;
    }
    return null;
  }

  bool get isAuthenticated => currentUser != null;

  Map<String, List<String>> get schedules => {
    for (final studio in Studio.values)
      studio.key: List<String>.from(
        _schedules[studio.key] ?? SeedData.defaultSchedules[studio.key] ?? [],
      ),
  };

  Map<String, int> get prices => {
    for (final studio in Studio.values)
      studio.key: _prices[studio.key] ?? studio.defaultPrice,
  };

  static Future<CustomerStore> load() async {
    final prefs = await SharedPreferences.getInstance();
    final store = CustomerStore._(prefs);
    store._bootstrap();
    return store;
  }

  void _bootstrap() {
    _movies = _readList<Movie>(_kMovies, Movie.fromJson);
    _migrateOnlinePosters();
    _customers = _readList<Customer>(_kCustomers, Customer.fromJson);
    _tickets = _readList<Ticket>(_kTickets, Ticket.fromJson);
    _occupiedSeats = _readStringList(
      _kOccupied,
      fallback: SeedData.occupiedSeats,
    );

    final rawSched = _prefs.getString(_kSchedules);
    _schedules = rawSched == null
        ? _deepSchedules(SeedData.defaultSchedules)
        : _parseSchedules(rawSched);

    final rawPrices = _prefs.getString(_kPrices);
    _prices = rawPrices == null
        ? Map<String, int>.from(SeedData.defaultPrices)
        : _parsePrices(rawPrices);

    _sessionCustomerId = _prefs.getInt(_kSession);
    _apiBase = CineGoApi.normalizeBaseUrl(
      _prefs.getString(_kApiBase) ?? CineGoApi.defaultBaseUrl(),
    );

    var changed = false;
    if (_movies.isEmpty) {
      _movies = SeedData.movies();
      changed = true;
    }
    if (_customers.isEmpty) {
      _customers = SeedData.customers();
      changed = true;
    }
    if (_tickets.isEmpty) {
      _tickets = SeedData.tickets();
      changed = true;
    }
    if (rawSched == null) {
      _writeSchedules(_schedules);
    }
    if (rawPrices == null) {
      _writePrices(_prices);
    }
    if (changed) _persistCore();
  }

  List<T> _readList<T>(String key, T Function(Map<String, dynamic>) fromJson) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((e) => fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Replaces the placeholder artwork used by older builds with the real movie
  /// posters. Runs once per revision so posters uploaded from the admin gallery
  /// are never overwritten afterwards.
  void _migrateOnlinePosters() {
    final revision = _prefs.getInt(_kPosterRevision) ?? 0;
    if (revision >= _posterRevision) return;

    if (_movies.isNotEmpty) {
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
      if (changed) _writeMovies();
    }
    _prefs.setInt(_kPosterRevision, _posterRevision);
  }

  List<String> _readStringList(String key, {required List<String> fallback}) {
    final raw = _prefs.getString(key);
    if (raw == null) return List<String>.from(fallback);
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return List<String>.from(fallback);
      return decoded.map((e) => e.toString()).toList();
    } catch (_) {
      return List<String>.from(fallback);
    }
  }

  Map<String, List<String>> _parseSchedules(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return _deepSchedules(SeedData.defaultSchedules);
      final result = <String, List<String>>{};
      for (final studio in Studio.values) {
        final value = decoded[studio.key];
        if (value is List && value.isNotEmpty) {
          result[studio.key] = value.map((e) => e.toString()).toList()..sort();
        } else {
          result[studio.key] = List<String>.from(
            SeedData.defaultSchedules[studio.key] ?? const ['12:00'],
          );
        }
      }
      return result;
    } catch (_) {
      return _deepSchedules(SeedData.defaultSchedules);
    }
  }

  Map<String, int> _parsePrices(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return Map<String, int>.from(SeedData.defaultPrices);
      final result = <String, int>{};
      for (final studio in Studio.values) {
        final value = decoded[studio.key];
        result[studio.key] = value is num ? value.toInt() : studio.defaultPrice;
      }
      return result;
    } catch (_) {
      return Map<String, int>.from(SeedData.defaultPrices);
    }
  }

  Map<String, List<String>> _deepSchedules(Map<String, List<String>> source) =>
      {for (final e in source.entries) e.key: List<String>.from(e.value)};

  void _persistCore() {
    _writeMovies();
    _writeCustomers();
    _writeTickets();
    _prefs.setString(_kOccupied, jsonEncode(_occupiedSeats));
  }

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

  // ---------------------------------------------------------------- sync/api

  void setApiBaseUrl(String value) {
    final normalized = CineGoApi.normalizeBaseUrl(value);
    if (normalized == _apiBase) return;
    _apiBase = normalized;
    _lastMoviesFetch = null;
    _serverOnline = null;
    _prefs.setString(_kApiBase, _apiBase);
    notifyListeners();
  }

  void _setServerOnline(bool value) {
    if (_serverOnline == value) return;
    _serverOnline = value;
    notifyListeners();
  }

  Future<bool> testApiConnection() async {
    final ok = await api.ping();
    _setServerOnline(ok);
    return ok;
  }

  /// Called when the app starts. Tries the saved address first, then finds the
  /// admin phone automatically (including a LAN scan) when it is unreachable.
  Future<void> initializeConnection() async {
    final reachable = await testApiConnection();
    if (reachable) return;
    await autoDiscoverServer(scanSubnet: true);
  }

  /// Called when the app returns to the foreground. Re-checks the saved server
  /// and scans again if needed, but at most once per minute.
  Future<void> ensureConnection() async {
    if (await testApiConnection()) return;
    final last = _lastScan;
    if (last != null &&
        DateTime.now().difference(last) < const Duration(minutes: 1)) {
      return;
    }
    await autoDiscoverServer(scanSubnet: true);
  }

  /// Finds the admin phone automatically and stores its LAN address.
  Future<String?> autoDiscoverServer({bool scanSubnet = false}) async {
    if (scanSubnet) _lastScan = DateTime.now();
    final discovered = await CineGoApi.discover(scanSubnet: scanSubnet);
    if (discovered == null || discovered.isEmpty) return null;
    final normalized = CineGoApi.normalizeBaseUrl(discovered);
    if (normalized == _apiBase) {
      _setServerOnline(true);
      return normalized;
    }
    _apiBase = normalized;
    _lastMoviesFetch = null;
    _prefs.setString(_kApiBase, _apiBase);
    _setServerOnline(true);
    return normalized;
  }

  /// Sends every local ticket that was created before the admin server was
  /// configured, regardless of which account created it. The admin keeps
  /// already-used tickets as used, so this is safe to call repeatedly.
  Future<int> syncAllTickets() async {
    var sent = 0;
    var allSynced = true;
    final local = List<Ticket>.from(_tickets);
    for (final ticket in local) {
      try {
        final saved = await api.pushTicket(ticket);
        _mergeRemoteTickets([saved]);
        sent++;
      } catch (_) {
        // Keep the local copy. The signed QR still works without the server.
        allSynced = false;
      }
    }
    _needsTicketPush = !allSynced;
    return sent;
  }

  /// Sends a newly created ticket to the admin app. The signed QR code still
  /// works when this fails, but syncing lets both apps share the used status.
  Future<bool> syncTicket(Ticket ticket) async {
    try {
      final saved = await api.pushTicket(ticket);
      _mergeRemoteTickets([saved]);
      return true;
    } catch (_) {
      _needsTicketPush = true;
      return false;
    }
  }

  /// Sends one registered customer to the admin app.
  Future<bool> syncCustomer(Customer customer) async {
    try {
      final saved = await api.pushCustomer(customer);
      _mergeRemoteCustomers([saved]);
      return true;
    } catch (_) {
      _needsCustomerPush = true;
      return false;
    }
  }

  /// Sends every local customer, including accounts registered while the
  /// admin server was unreachable.
  Future<int> syncAllCustomers() async {
    var sent = 0;
    var allSynced = true;
    for (final customer in List<Customer>.from(_customers)) {
      try {
        final saved = await api.pushCustomer(customer);
        _mergeRemoteCustomers([saved]);
        sent++;
      } catch (_) {
        allSynced = false;
      }
    }
    _needsCustomerPush = !allSynced;
    return sent;
  }

  /// Pulls the movie catalog from the admin app. This runs separately from the
  /// ticket sync so new movies also appear for guests who are not logged in.
  /// Set [force] to bypass the short throttle when the user opens Beranda.
  Future<bool> refreshMovies({bool force = false}) async {
    final now = DateTime.now();
    final last = _lastMoviesFetch;
    if (!force &&
        last != null &&
        now.difference(last) < const Duration(seconds: 5)) {
      return false;
    }
    _lastMoviesFetch = now;
    try {
      final remote = await api.fetchMovies();
      _mergeRemoteMovies(remote);
      return true;
    } catch (_) {
      // Keep the local movie list when the admin app is unreachable.
      return false;
    }
  }

  /// Pulls the latest validation status for every ticket known by the admin
  /// app. The admin is the source of truth for the active/validated status.
  Future<bool> refreshTickets() async {
    if (_refreshing) return false;
    _refreshing = true;
    try {
      var connected = false;
      try {
        final remote = await api.fetchTickets();
        _mergeRemoteTickets(remote);
        connected = true;
      } catch (_) {
        // The saved IP may be stale (for example after the router assigned a
        // new address). Try to find the admin phone again, but do not run a
        // broadcast on every poll while the admin app is closed.
        final now = DateTime.now();
        final last = _lastDiscoveryAttempt;
        final canDiscover =
            last == null || now.difference(last) > const Duration(seconds: 12);
        if (canDiscover) {
          _lastDiscoveryAttempt = now;
          // Broadcast is cheap. A full subnet scan is heavier, so only run it
          // occasionally as a fallback when the router drops broadcasts.
          final canScan =
              _lastScan == null ||
              now.difference(_lastScan!) > const Duration(minutes: 2);
          final discovered = await autoDiscoverServer(scanSubnet: canScan);
          if (discovered != null) {
            try {
              final remote = await api.fetchTickets();
              _mergeRemoteTickets(remote);
              connected = true;
            } catch (_) {
              connected = false;
            }
          }
        }
      }

      // Movie changes made by the admin are pulled on the same cycle. This is
      // independent of login so guests browsing the catalog stay in sync, and
      // an older admin build without /api/movies is simply ignored.
      await refreshMovies();

      // Once the server is reachable, resend everything that was created
      // while it was offline: tickets (manual validation needs the full
      // ticket data on the admin phone) and registered customers. The two
      // flags are separate so a successful ticket sync cannot skip customers.
      if (connected) {
        if (_needsTicketPush) await syncAllTickets();
        if (_needsCustomerPush) await syncAllCustomers();
      }
      _setServerOnline(connected);
      return connected;
    } finally {
      _refreshing = false;
    }
  }

  void _mergeRemoteTickets(List<Ticket> remote) {
    if (remote.isEmpty) return;
    var changed = false;
    for (final ticket in remote) {
      var index = _tickets.indexWhere((t) => t.code == ticket.code);
      if (index < 0) {
        final code = _normalizeCode(ticket.code);
        index = _tickets.indexWhere((t) => _normalizeCode(t.code) == code);
      }
      if (index >= 0) {
        final existing = _tickets[index];
        // The admin may have imported the ticket from a signed QR payload,
        // which does not carry the poster URL. Keep the local poster in that
        // case so the customer's ticket card does not lose its artwork.
        if (ticket.poster.isEmpty) ticket.poster = existing.poster;
        if (jsonEncode(existing.toJson()) != jsonEncode(ticket.toJson())) {
          _tickets[index] = ticket;
          changed = true;
        }
      } else {
        _tickets.insert(0, ticket);
        changed = true;
      }
    }
    if (!changed) return;
    _writeTickets();
    notifyListeners();
  }

  void _mergeRemoteMovies(List<Movie> remote) {
    if (remote.isEmpty) return;
    var changed = false;
    for (final movie in remote) {
      final index = _movies.indexWhere((m) => m.id == movie.id);
      if (index >= 0) {
        if (jsonEncode(_movies[index].toJson()) != jsonEncode(movie.toJson())) {
          _movies[index] = movie;
          changed = true;
        }
      } else {
        _movies.add(movie);
        changed = true;
      }
    }
    if (!changed) return;
    _writeMovies();
    notifyListeners();
  }

  /// Keeps local customer ids intact so the login session remains valid even
  /// when the admin app matched an account by e-mail or phone instead of id.
  void _mergeRemoteCustomers(List<Customer> remote) {
    if (remote.isEmpty) return;
    var changed = false;
    for (final saved in remote) {
      var index = _customers.indexWhere((c) => c.id == saved.id);
      if (index < 0) {
        final email = saved.email.trim().toLowerCase();
        final phone = saved.phone.trim();
        index = _customers.indexWhere(
          (c) => c.email.trim().toLowerCase() == email,
        );
        if (index < 0) {
          index = _customers.indexWhere((c) => c.phone.trim() == phone);
        }
      }
      if (index < 0) {
        _customers.add(saved);
        changed = true;
        continue;
      }

      final existing = _customers[index];
      final updated = Customer(
        id: existing.id,
        name: saved.name,
        email: saved.email,
        phone: saved.phone,
        password: saved.password,
      );
      if (jsonEncode(existing.toJson()) != jsonEncode(updated.toJson())) {
        _customers[index] = updated;
        changed = true;
      }
    }
    if (!changed) return;
    _writeCustomers();
    notifyListeners();
  }

  static String _normalizeCode(String value) =>
      value.trim().toUpperCase().replaceAll(' ', '');

  // -------------------------------------------------------------------- auth

  String? login({required String identifier, required String password}) {
    final id = identifier.trim().toLowerCase();
    final pw = password.trim();
    for (final c in _customers) {
      if ((c.email.toLowerCase() == id || c.phone == identifier.trim()) &&
          c.password == pw) {
        _sessionCustomerId = c.id;
        _prefs.setInt(_kSession, c.id);
        notifyListeners();
        return null;
      }
    }
    return 'Email/No. HP atau kata sandi tidak cocok.';
  }

  String? register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) {
    final normalizedEmail = email.trim().toLowerCase();
    if (_customers.any((c) => c.email.toLowerCase() == normalizedEmail)) {
      return 'Email sudah terdaftar.';
    }
    final customer = Customer(
      id: DateTime.now().millisecondsSinceEpoch,
      name: name.trim(),
      email: email.trim(),
      phone: phone.trim(),
      password: password.trim(),
    );
    _customers.add(customer);
    _sessionCustomerId = customer.id;
    _prefs.setInt(_kSession, customer.id);
    _writeCustomers();
    notifyListeners();
    // Fire-and-forget: registration should not wait for the admin phone, but
    // the account is resent automatically once the server is reachable.
    unawaited(syncCustomer(customer));
    return null;
  }

  void logout() {
    _sessionCustomerId = null;
    _prefs.remove(_kSession);
    notifyListeners();
  }

  // ----------------------------------------------------------------- profile

  String? updateProfile({
    required String name,
    required String email,
    required String phone,
  }) {
    final user = currentUser;
    if (user == null) return 'Sesi tidak valid.';
    final normalizedEmail = email.trim().toLowerCase();
    final duplicate = _customers.any(
      (c) => c.id != user.id && c.email.toLowerCase() == normalizedEmail,
    );
    if (duplicate) return 'Email sudah digunakan pelanggan lain.';
    user.name = name.trim();
    user.email = email.trim();
    user.phone = phone.trim();
    _syncTicketCustomerName(user);
    _writeCustomers();
    _writeTickets();
    notifyListeners();
    unawaited(syncCustomer(user));
    return null;
  }

  String? updatePassword({
    required String oldPassword,
    required String newPassword,
  }) {
    final user = currentUser;
    if (user == null) return 'Sesi tidak valid.';
    if (user.password != oldPassword) return 'Kata sandi lama tidak sesuai.';
    user.password = newPassword;
    _writeCustomers();
    notifyListeners();
    unawaited(syncCustomer(user));
    return null;
  }

  void _syncTicketCustomerName(Customer user) {
    for (final t in _tickets) {
      if (t.customerId == user.id) t.customerName = user.name;
    }
  }

  // -------------------------------------------------------------- tickets/orders

  List<Ticket> get myTickets {
    final user = currentUser;
    if (user == null) return const [];
    return _tickets.where((t) => t.customerId == user.id).toList();
  }

  Ticket createTicket({
    required Movie movie,
    required String datetime,
    required String format,
    required List<String> seats,
    required String method,
    required int total,
  }) {
    final user = currentUser!;
    final code =
        'CGV${DateTime.now().millisecondsSinceEpoch.toString().padLeft(13, '0').substring(3)}';
    final ticket = Ticket(
      code: code,
      customerId: user.id,
      customerName: user.name,
      title: movie.title,
      poster: movie.poster,
      datetime: datetime,
      format: format,
      seats: List<String>.from(seats)..sort(),
      method: method,
      total: total,
      status: 'active',
    );
    for (final seat in ticket.seats) {
      if (!_occupiedSeats.contains(seat)) _occupiedSeats.add(seat);
    }
    _tickets.insert(0, ticket);
    _writeTickets();
    _prefs.setString(_kOccupied, jsonEncode(_occupiedSeats));
    notifyListeners();
    return ticket;
  }

  bool isSeatOccupied(String seat) => _occupiedSeats.contains(seat);
}
