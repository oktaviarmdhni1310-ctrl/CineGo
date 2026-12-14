import 'dart:convert';
import 'dart:io';

import 'package:cinego_customer/src/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'syncAllTickets resends tickets created before server configuration',
    () async {
      HttpOverrides.global = null;
      SharedPreferences.setMockInitialValues({});

      final received = <String>[];
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      server.listen((request) async {
        request.response.headers.contentType = ContentType.json;
        if (request.method == 'GET' && request.uri.path == '/health') {
          request.response.write(jsonEncode({'ok': true}));
        } else if (request.method == 'POST' &&
            request.uri.path == '/api/tickets') {
          final body =
              jsonDecode(await utf8.decoder.bind(request).join())
                  as Map<String, dynamic>;
          received.add(body['code'] as String);
          request.response.write(jsonEncode({'ticket': body}));
        } else {
          request.response.statusCode = HttpStatus.notFound;
        }
        await request.response.close();
      });

      final store = await CustomerStore.load();
      expect(
        store.login(identifier: 'febrian@cinego.id', password: '123456'),
        isNull,
      );

      store.setApiBaseUrl('http://127.0.0.1:${server.port}');
      expect(await store.testApiConnection(), isTrue);

      final sent = await store.syncAllTickets();
      expect(sent, 3);
      expect(received, contains('CGV202611251930'));
      expect(received, contains('CGV202611261500'));
      expect(received, contains('CGV202611262030'));
    },
  );
}
