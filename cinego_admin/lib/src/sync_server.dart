import 'dart:convert';
import 'dart:io';

import 'models.dart';
import 'store.dart';
import 'sync_config.dart';

/// A small HTTP server embedded in the admin app. It is the bridge between the
/// customer app and the admin app: customers push tickets here, the admin
/// validates them, and customers pull the updated status (active/used).
class CineGoSyncServer {
  CineGoSyncServer._();

  static HttpServer? _server;
  static RawDatagramSocket? _discovery;

  static int? get port => _server?.port;

  static Future<void> start(AppStore store) async {
    if (_server != null) return;

    for (var port = CineGoSync.port; port < CineGoSync.port + 6; port++) {
      try {
        final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
        _server = server;
        final urls = await _addresses(port);
        store.setServerStatus(running: true, urls: urls);
        _startDiscovery(urls);
        server.listen(
          (request) => _handle(request, store),
          onError: (Object error) {
            store.setServerStatus(
              running: true,
              urls: urls,
              error: 'Server error: $error',
            );
          },
        );
        return;
      } on SocketException catch (error) {
        if (port == CineGoSync.port + 5) {
          store.setServerStatus(
            running: false,
            error:
                'Tidak dapat membuka port ${CineGoSync.port}-'
                '${CineGoSync.port + 5}: ${error.message}',
          );
        }
      }
    }
  }

  /// Listens for UDP discovery pings from the customer app. Replying with the
  /// same LAN URL shown in the admin app removes the need to type an IP.
  static void _startDiscovery(List<String> urls) {
    final lanUrl = urls.firstWhere(
      (url) => !url.contains('localhost'),
      orElse: () => urls.first,
    );
    RawDatagramSocket.bind(
          InternetAddress.anyIPv4,
          CineGoSync.discoveryPort,
          reuseAddress: true,
        )
        .then((socket) {
          _discovery = socket;
          socket.broadcastEnabled = true;
          socket.listen((event) {
            if (event != RawSocketEvent.read) return;
            final datagram = socket.receive();
            if (datagram == null) return;
            final message = utf8
                .decode(datagram.data, allowMalformed: true)
                .trim();
            if (message != 'CINEGO-DISCOVER') return;
            socket.send(
              utf8.encode('CINEGO-SERVER:$lanUrl'),
              datagram.address,
              datagram.port,
            );
          });
        })
        .catchError((Object _) {
          // Discovery is a convenience; manual IP entry still works without it.
        });
  }

  /// Stops the server. Used by tests; the app keeps it running for its whole
  /// lifetime.
  static Future<void> stop() async {
    _discovery?.close();
    _discovery = null;
    await _server?.close(force: true);
    _server = null;
  }

  static Future<List<String>> _addresses(int port) async {
    final wifi = <String>[];
    final other = <String>[];
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
      );
      for (final interface in interfaces) {
        final name = interface.name.toLowerCase();
        // Skip interfaces that cannot be reached from another phone on the
        // same Wi-Fi: mobile data, VPN tunnels and loopback.
        if (name.contains('rmnet') ||
            name.contains('ccmni') ||
            name.contains('tun') ||
            name.contains('ppp') ||
            name.contains('dummy')) {
          continue;
        }
        final isWifi =
            name.contains('wlan') ||
            name.contains('wifi') ||
            name.contains('wi-fi');
        for (final address in interface.addresses) {
          if (address.isLoopback) continue;
          if (address.address.startsWith('169.254.')) continue;
          final url = 'http://${address.address}:$port';
          final list = isWifi ? wifi : other;
          if (!list.contains(url) && !wifi.contains(url)) list.add(url);
        }
      }
    } catch (_) {
      // The localhost address is still useful when network interfaces cannot
      // be inspected.
    }
    // Wi-Fi first so the address shown to the user is the one reachable from
    // the customer phone. localhost is kept last and is only useful on desktop.
    return [...wifi, ...other, 'http://localhost:$port'];
  }

  static Future<void> _handle(HttpRequest request, AppStore store) async {
    final response = request.response;
    response.headers
      ..set('Access-Control-Allow-Origin', '*')
      ..set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS')
      ..set('Access-Control-Allow-Headers', 'Content-Type, X-CineGo-Token')
      ..set('Content-Type', 'application/json; charset=utf-8');

    if (request.method == 'OPTIONS') {
      response.statusCode = HttpStatus.noContent;
      await response.close();
      return;
    }

    try {
      final path = request.uri.path;

      if (request.method == 'GET' &&
          (path == '/health' || path == '/api/health')) {
        await _json(response, HttpStatus.ok, {
          'ok': true,
          'service': 'cinego-sync',
          'time': DateTime.now().toIso8601String(),
        });
        return;
      }

      if (request.headers.value('x-cinego-token') != CineGoSync.token) {
        await _json(response, HttpStatus.unauthorized, {
          'error': 'Token sinkronisasi tidak valid.',
        });
        return;
      }

      if (request.method == 'GET' && path == '/api/movies') {
        await _json(response, HttpStatus.ok, {
          'movies': [for (final movie in store.movies) movie.toJson()],
        });
        return;
      }

      if (request.method == 'GET' && path == '/api/customers') {
        await _json(response, HttpStatus.ok, {
          'customers': [
            for (final customer in store.customers) customer.toJson(),
          ],
        });
        return;
      }

      if (request.method == 'POST' && path == '/api/customers') {
        final body = await _readJson(request);
        if (body == null) {
          await _json(response, HttpStatus.badRequest, {
            'error': 'Body JSON tidak valid.',
          });
          return;
        }
        final customer = Customer.fromJson(body);
        if (customer.email.trim().isEmpty || customer.phone.trim().isEmpty) {
          await _json(response, HttpStatus.badRequest, {
            'error': 'Email dan nomor HP wajib diisi.',
          });
          return;
        }
        final saved = store.importExternalCustomer(customer);
        await _json(response, HttpStatus.ok, {'customer': saved.toJson()});
        return;
      }

      if (request.method == 'GET' && path == '/api/tickets') {
        final customerId = int.tryParse(
          request.uri.queryParameters['customerId'] ?? '',
        );
        final tickets = customerId == null
            ? store.tickets
            : store.tickets
                  .where((ticket) => ticket.customerId == customerId)
                  .toList();
        await _json(response, HttpStatus.ok, {
          'tickets': [for (final ticket in tickets) ticket.toJson()],
        });
        return;
      }

      if (request.method == 'POST' && path == '/api/tickets') {
        final body = await _readJson(request);
        if (body == null) {
          await _json(response, HttpStatus.badRequest, {
            'error': 'Body JSON tidak valid.',
          });
          return;
        }
        final ticket = Ticket.fromJson(body);
        if (ticket.code.trim().isEmpty) {
          await _json(response, HttpStatus.badRequest, {
            'error': 'Kode tiket wajib diisi.',
          });
          return;
        }
        final saved = store.importExternalTicket(ticket);
        await _json(response, HttpStatus.ok, {'ticket': saved.toJson()});
        return;
      }

      const validateSuffix = '/validate';
      if (request.method == 'POST' &&
          path.startsWith('/api/tickets/') &&
          path.endsWith(validateSuffix)) {
        final encoded = path.substring(
          '/api/tickets/'.length,
          path.length - validateSuffix.length,
        );
        final result = store.validateTicket(Uri.decodeComponent(encoded));
        await _json(
          response,
          result.verdict == TicketVerdict.notFound
              ? HttpStatus.notFound
              : HttpStatus.ok,
          {
            'verdict': switch (result.verdict) {
              TicketVerdict.valid => 'valid',
              TicketVerdict.alreadyUsed => 'alreadyUsed',
              TicketVerdict.notFound => 'notFound',
            },
            'code': result.code,
            if (result.ticket != null) 'ticket': result.ticket!.toJson(),
          },
        );
        return;
      }

      if (request.method == 'GET' && path.startsWith('/api/tickets/')) {
        final code = Uri.decodeComponent(
          path.substring('/api/tickets/'.length),
        );
        final ticket = store.ticketByCode(code);
        if (ticket == null) {
          await _json(response, HttpStatus.notFound, {
            'error': 'Tiket tidak ditemukan.',
          });
          return;
        }
        await _json(response, HttpStatus.ok, {'ticket': ticket.toJson()});
        return;
      }

      await _json(response, HttpStatus.notFound, {
        'error': 'Endpoint tidak ditemukan.',
      });
    } catch (error) {
      await _json(response, HttpStatus.internalServerError, {
        'error': error.toString(),
      });
    }
  }

  static Future<Map<String, dynamic>?> _readJson(HttpRequest request) async {
    try {
      final raw = await utf8.decoder.bind(request).join();
      if (raw.trim().isEmpty) return <String, dynamic>{};
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {
      // Fall through and report an invalid body.
    }
    return null;
  }

  static Future<void> _json(
    HttpResponse response,
    int status,
    Map<String, dynamic> body,
  ) async {
    response.statusCode = status;
    response.write(jsonEncode(body));
    await response.close();
  }
}
