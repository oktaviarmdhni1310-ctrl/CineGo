import 'dart:convert';
import 'dart:io';

import 'package:cinego_admin/src/models.dart';
import 'package:cinego_admin/src/store.dart';
import 'package:cinego_admin/src/sync_config.dart';
import 'package:cinego_admin/src/sync_server.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('sync server pushes tickets and enforces single use', () async {
    // flutter_test installs a mock HttpClient by default; this test needs the
    // real loopback connection to exercise the route handler.
    HttpOverrides.global = null;

    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();
    await CineGoSyncServer.start(store);
    addTearDown(CineGoSyncServer.stop);

    final port = CineGoSyncServer.port;
    expect(port, isNotNull);

    final ticket = Ticket(
      code: 'CGSERVER1',
      customerId: 77,
      customerName: 'Rina',
      title: 'Film Server',
      poster: '',
      datetime: '3 Des 2026 • 18:00',
      format: 'Velvet / Premier',
      seats: const ['A1'],
      method: 'GoPay',
      total: 120000,
      status: 'active',
    );

    final client = HttpClient();
    addTearDown(client.close);

    Future<Map<String, dynamic>> post(
      String path,
      Map<String, dynamic> body,
    ) async {
      final request = await client.postUrl(
        Uri.parse('http://127.0.0.1:$port$path'),
      );
      request.headers.contentType = ContentType.json;
      request.headers.set('x-cinego-token', CineGoSync.token);
      request.write(jsonEncode(body));
      final response = await request.close();
      final raw = await utf8.decoder.bind(response).join();
      return jsonDecode(raw) as Map<String, dynamic>;
    }

    final pushed = await post('/api/tickets', ticket.toJson());
    expect((pushed['ticket'] as Map<String, dynamic>)['status'], 'active');

    final first = await post('/api/tickets/CGSERVER1/validate', {});
    expect(first['verdict'], 'valid');

    final second = await post('/api/tickets/CGSERVER1/validate', {});
    expect(second['verdict'], 'alreadyUsed');

    final third = await post('/api/tickets/CGSERVER1/validate', {});
    expect(third['verdict'], 'alreadyUsed');
  });

  test('sync server shares movies and registered customers', () async {
    HttpOverrides.global = null;

    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();
    await CineGoSyncServer.start(store);
    addTearDown(CineGoSyncServer.stop);

    final port = CineGoSyncServer.port;
    expect(port, isNotNull);

    final client = HttpClient();
    addTearDown(client.close);

    Future<Map<String, dynamic>> get(String path) async {
      final request = await client.getUrl(
        Uri.parse('http://127.0.0.1:$port$path'),
      );
      request.headers.set('x-cinego-token', CineGoSync.token);
      final response = await request.close();
      final raw = await utf8.decoder.bind(response).join();
      return jsonDecode(raw) as Map<String, dynamic>;
    }

    Future<Map<String, dynamic>> post(
      String path,
      Map<String, dynamic> body,
    ) async {
      final request = await client.postUrl(
        Uri.parse('http://127.0.0.1:$port$path'),
      );
      request.headers.contentType = ContentType.json;
      request.headers.set('x-cinego-token', CineGoSync.token);
      request.write(jsonEncode(body));
      final response = await request.close();
      final raw = await utf8.decoder.bind(response).join();
      return jsonDecode(raw) as Map<String, dynamic>;
    }

    final movie = Movie(
      id: 990001,
      status: MovieStatus.now,
      release: '2 Des 2026',
      title: 'Film Baru Admin',
      rating: '13+',
      duration: '110 menit',
      genres: const ['Drama'],
      director: 'Sutradara',
      castMembers: 'Pemain',
      synopsis: 'Sinopsis film baru.',
      poster: '',
    );
    store.saveMovie(movie);

    final movies = await get('/api/movies');
    final returned = (movies['movies'] as List).cast<Map<String, dynamic>>();
    expect(returned.any((m) => m['title'] == 'Film Baru Admin'), isTrue);

    final customer = Customer(
      id: 880001,
      name: 'Pelanggan Server',
      email: 'server@cinego.id',
      phone: '081200001111',
      password: '123456',
    );
    final pushed = await post('/api/customers', customer.toJson());
    expect(
      (pushed['customer'] as Map<String, dynamic>)['email'],
      'server@cinego.id',
    );

    final customers = await get('/api/customers');
    final list = (customers['customers'] as List).cast<Map<String, dynamic>>();
    expect(list.any((c) => c['email'] == 'server@cinego.id'), isTrue);
  });
}
