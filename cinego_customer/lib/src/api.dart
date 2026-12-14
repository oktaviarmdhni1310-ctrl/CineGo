import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'models.dart';
import 'sync_config.dart';

class CineGoApiException implements Exception {
  const CineGoApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Client for the small sync server embedded in the CineGo admin app.
class CineGoApi {
  CineGoApi({String? baseUrl})
    : baseUrl = normalizeBaseUrl(baseUrl ?? defaultBaseUrl());

  final String baseUrl;

  static const _timeout = Duration(seconds: 5);

  static String defaultBaseUrl() {
    // Android emulator reaches the host machine through 10.0.2.2. On Windows
    // (and desktop in general) the admin app runs on the same machine.
    return defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:${CineGoSync.port}'
        : 'http://localhost:${CineGoSync.port}';
  }

  static String normalizeBaseUrl(String value) {
    var result = value.trim();
    if (result.isEmpty) result = defaultBaseUrl();
    if (!result.startsWith('http://') && !result.startsWith('https://')) {
      result = 'http://$result';
    }
    return result.replaceAll(RegExp(r'/+$'), '');
  }

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'X-CineGo-Token': CineGoSync.token,
  };

  Future<bool> ping() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/health'))
          .timeout(_timeout);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Finds the admin phone on the same Wi-Fi. First tries a UDP broadcast, then
  /// optionally scans the local /24 network for the embedded server. The scan
  /// is a fallback for Wi-Fi networks that block broadcast traffic.
  static Future<String?> discover({
    Duration timeout = const Duration(milliseconds: 1500),
    bool scanSubnet = false,
  }) async {
    final fromUdp = await _discoverUdp(timeout);
    if (fromUdp != null) return fromUdp;
    if (!scanSubnet) return null;
    return _scanLan();
  }

  static Future<String?> _discoverUdp(Duration timeout) async {
    RawDatagramSocket? socket;
    StreamSubscription<RawSocketEvent>? subscription;
    Timer? timer;
    try {
      socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      socket.broadcastEnabled = true;
      final completer = Completer<String?>();
      void finish(String? value) {
        if (!completer.isCompleted) completer.complete(value);
      }

      subscription = socket.listen((event) {
        if (event != RawSocketEvent.read) return;
        final datagram = socket!.receive();
        if (datagram == null) return;
        final text = utf8.decode(datagram.data, allowMalformed: true).trim();
        if (!text.startsWith('CINEGO-SERVER:')) return;
        final url = text.substring('CINEGO-SERVER:'.length).trim();
        if (url.isNotEmpty) finish(normalizeBaseUrl(url));
      });

      // Some phones route the limited broadcast (255.255.255.255) through the
      // mobile-data interface, so it never reaches the admin phone on Wi-Fi.
      // Also send to the broadcast address of every local /24 subnet, which
      // always leaves through the matching Wi-Fi interface.
      final targets = <String>{'255.255.255.255'};
      try {
        final interfaces = await NetworkInterface.list(
          type: InternetAddressType.IPv4,
        );
        for (final interface in interfaces) {
          final name = interface.name.toLowerCase();
          if (name.contains('rmnet') ||
              name.contains('ccmni') ||
              name.contains('tun') ||
              name.contains('ppp') ||
              name.contains('dummy')) {
            continue;
          }
          for (final address in interface.addresses) {
            if (address.isLoopback) continue;
            final raw = address.rawAddress;
            if (raw.length != 4) continue;
            if (raw[0] == 169 && raw[1] == 254) continue;
            targets.add('${raw[0]}.${raw[1]}.${raw[2]}.255');
          }
        }
      } catch (_) {
        // The limited broadcast is enough when interfaces cannot be read.
      }
      for (final target in targets) {
        try {
          socket.send(
            utf8.encode('CINEGO-DISCOVER'),
            InternetAddress(target),
            CineGoSync.discoveryPort,
          );
        } catch (_) {
          // Keep trying the other broadcast addresses.
        }
      }
      timer = Timer(timeout, () => finish(null));
      return await completer.future;
    } catch (_) {
      return null;
    } finally {
      timer?.cancel();
      await subscription?.cancel();
      socket?.close();
    }
  }

  static const List<int> _scanPorts = [
    CineGoSync.port,
    CineGoSync.port + 1,
    CineGoSync.port + 2,
    CineGoSync.port + 3,
    CineGoSync.port + 4,
    CineGoSync.port + 5,
  ];

  /// Probes every host on the phone's /24 Wi-Fi subnet for the admin server.
  /// This works even when the router drops UDP broadcasts.
  static Future<String?> _scanLan() async {
    final hosts = <String>{};
    final ownAddresses = <String>{};
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
      );
      for (final interface in interfaces) {
        final name = interface.name.toLowerCase();
        if (name.contains('rmnet') ||
            name.contains('ccmni') ||
            name.contains('tun') ||
            name.contains('ppp') ||
            name.contains('dummy')) {
          continue;
        }
        for (final address in interface.addresses) {
          if (address.isLoopback) continue;
          final raw = address.rawAddress;
          if (raw.length != 4) continue;
          if (raw[0] == 169 && raw[1] == 254) continue;
          ownAddresses.add(address.address);
          final prefix = '${raw[0]}.${raw[1]}.${raw[2]}';
          for (var i = 1; i <= 254; i++) {
            hosts.add('$prefix.$i');
          }
        }
      }
    } catch (_) {
      return null;
    }
    hosts.removeAll(ownAddresses);
    if (hosts.isEmpty) return null;

    final candidates = hosts.toList();
    for (final port in _scanPorts) {
      final found = await _firstHealthy(candidates, port);
      if (found != null) return 'http://$found:$port';
    }
    return null;
  }

  static Future<String?> _firstHealthy(List<String> hosts, int port) async {
    final queue = List<String>.from(hosts);
    String? result;
    Future<void> worker() async {
      while (queue.isNotEmpty && result == null) {
        final host = queue.removeLast();
        if (await _isCineGoServer(host, port)) {
          result ??= host;
        }
      }
    }

    await Future.wait([for (var i = 0; i < 48; i++) worker()]);
    return result;
  }

  static Future<bool> _isCineGoServer(String host, int port) async {
    Socket? socket;
    try {
      socket = await Socket.connect(
        host,
        port,
        timeout: const Duration(milliseconds: 400),
      );
      socket.destroy();
    } catch (_) {
      return false;
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(milliseconds: 500);
    try {
      final request = await client
          .getUrl(Uri.parse('http://$host:$port/health'))
          .timeout(const Duration(milliseconds: 800));
      final response = await request.close().timeout(
        const Duration(milliseconds: 800),
      );
      final body = await utf8.decoder
          .bind(response)
          .join()
          .timeout(const Duration(milliseconds: 800));
      return response.statusCode == 200 && body.contains('cinego-sync');
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  Future<Ticket> pushTicket(Ticket ticket) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/api/tickets'),
          headers: _headers,
          body: jsonEncode(ticket.toJson()),
        )
        .timeout(_timeout);

    if (response.statusCode != 200) {
      throw CineGoApiException(
        'Server menolak tiket (HTTP ${response.statusCode}).',
      );
    }
    final decoded = _decodeObject(response.body);
    final rawTicket = decoded['ticket'];
    if (rawTicket is! Map) {
      throw const CineGoApiException('Respons server tidak berisi tiket.');
    }
    return Ticket.fromJson(Map<String, dynamic>.from(rawTicket));
  }

  /// Pulls every ticket known by the admin app. Tickets are merged by code on
  /// the customer side, so validation updates are received even if the ticket
  /// was created by another account on the same phone.
  Future<List<Ticket>> fetchTickets() async {
    final uri = Uri.parse('$baseUrl/api/tickets');
    final response = await http.get(uri, headers: _headers).timeout(_timeout);

    if (response.statusCode != 200) {
      throw CineGoApiException(
        'Server tidak dapat mengambil tiket (HTTP ${response.statusCode}).',
      );
    }
    final decoded = _decodeObject(response.body);
    final rawTickets = decoded['tickets'];
    if (rawTickets is! List) return const [];
    return [
      for (final raw in rawTickets.whereType<Map>())
        Ticket.fromJson(Map<String, dynamic>.from(raw)),
    ];
  }

  Future<List<Movie>> fetchMovies() async {
    final response = await http
        .get(Uri.parse('$baseUrl/api/movies'), headers: _headers)
        .timeout(_timeout);

    if (response.statusCode != 200) {
      throw CineGoApiException(
        'Server tidak dapat mengambil film (HTTP ${response.statusCode}).',
      );
    }
    final decoded = _decodeObject(response.body);
    final rawMovies = decoded['movies'];
    if (rawMovies is! List) return const [];
    return [
      for (final raw in rawMovies.whereType<Map>())
        Movie.fromJson(Map<String, dynamic>.from(raw)),
    ];
  }

  /// Sends a newly registered customer to the admin app so the customer list
  /// there stays in sync.
  Future<Customer> pushCustomer(Customer customer) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/api/customers'),
          headers: _headers,
          body: jsonEncode(customer.toJson()),
        )
        .timeout(_timeout);

    if (response.statusCode != 200) {
      throw CineGoApiException(
        'Server menolak pelanggan (HTTP ${response.statusCode}).',
      );
    }
    final decoded = _decodeObject(response.body);
    final rawCustomer = decoded['customer'];
    if (rawCustomer is! Map) {
      throw const CineGoApiException('Respons server tidak berisi pelanggan.');
    }
    return Customer.fromJson(Map<String, dynamic>.from(rawCustomer));
  }

  Future<List<Customer>> fetchCustomers() async {
    final response = await http
        .get(Uri.parse('$baseUrl/api/customers'), headers: _headers)
        .timeout(_timeout);
    if (response.statusCode != 200) {
      throw CineGoApiException(
        'Server tidak dapat mengambil pelanggan '
        '(HTTP ${response.statusCode}).',
      );
    }
    final decoded = _decodeObject(response.body);
    final rawCustomers = decoded['customers'];
    if (rawCustomers is! List) return const [];
    return [
      for (final raw in rawCustomers.whereType<Map>())
        Customer.fromJson(Map<String, dynamic>.from(raw)),
    ];
  }

  Map<String, dynamic> _decodeObject(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {
      // Reported below.
    }
    throw const CineGoApiException('Respons server bukan JSON yang valid.');
  }
}
