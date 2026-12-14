import 'dart:convert';
import 'dart:io';

import 'package:cinego_customer/src/api.dart';
import 'package:cinego_customer/src/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('api pushes and fetches tickets over HTTP', () async {
    HttpOverrides.global = null;

    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));

    final ticket = Ticket(
      code: 'CGAPI1',
      customerId: 11,
      customerName: 'Dewi',
      title: 'Film API',
      poster: '',
      datetime: '4 Des 2026 • 19:30',
      format: 'Reguler 2D',
      seats: const ['D4'],
      method: 'GoPay',
      total: 60000,
      status: 'active',
    );

    server.listen((request) async {
      request.response.headers.contentType = ContentType.json;
      if (request.method == 'POST' && request.uri.path == '/api/tickets') {
        final body = await utf8.decoder.bind(request).join();
        final received = Ticket.fromJson(
          jsonDecode(body) as Map<String, dynamic>,
        );
        request.response.write(jsonEncode({'ticket': received.toJson()}));
      } else if (request.method == 'GET' &&
          request.uri.path == '/api/tickets') {
        final used = ticket.toJson()..['status'] = 'done';
        request.response.write(
          jsonEncode({
            'tickets': [used],
          }),
        );
      } else {
        request.response.statusCode = HttpStatus.notFound;
      }
      await request.response.close();
    });

    final api = CineGoApi(baseUrl: 'http://127.0.0.1:${server.port}');
    expect(await api.ping(), isFalse); // /health is not implemented here.

    final pushed = await api.pushTicket(ticket);
    expect(pushed.code, 'CGAPI1');
    expect(pushed.status, 'active');

    final fetched = await api.fetchTickets();
    expect(fetched, hasLength(1));
    expect(fetched.first.code, 'CGAPI1');
    expect(fetched.first.isValidated, isTrue);
  });

  test('api pushes and fetches registered customers over HTTP', () async {
    HttpOverrides.global = null;

    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));

    var stored = Customer(
      id: 42,
      name: 'Pelanggan Baru',
      email: 'baru@cinego.id',
      phone: '081234567899',
      password: '123456',
    );

    server.listen((request) async {
      request.response.headers.contentType = ContentType.json;
      if (request.method == 'POST' && request.uri.path == '/api/customers') {
        final body = await utf8.decoder.bind(request).join();
        stored = Customer.fromJson(jsonDecode(body) as Map<String, dynamic>);
        request.response.write(jsonEncode({'customer': stored.toJson()}));
      } else if (request.method == 'GET' &&
          request.uri.path == '/api/customers') {
        request.response.write(
          jsonEncode({
            'customers': [stored.toJson()],
          }),
        );
      } else {
        request.response.statusCode = HttpStatus.notFound;
      }
      await request.response.close();
    });

    final api = CineGoApi(baseUrl: 'http://127.0.0.1:${server.port}');
    final pushed = await api.pushCustomer(stored);
    expect(pushed.email, 'baru@cinego.id');

    final fetched = await api.fetchCustomers();
    expect(fetched, hasLength(1));
    expect(fetched.first.name, 'Pelanggan Baru');
  });
}
