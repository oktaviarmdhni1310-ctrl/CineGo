import 'package:cinego_admin/src/models.dart';
import 'package:cinego_admin/src/store.dart';
import 'package:cinego_admin/src/ticket_codec.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('signed customer QR is imported and can only be used once', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();

    final ticket = Ticket(
      code: 'CGTEST123',
      customerId: 99,
      customerName: 'Budi',
      title: 'Film Uji',
      poster: '',
      datetime: '1 Des 2026 • 19:00',
      format: 'Reguler 2D',
      seats: const ['B4', 'B5'],
      method: 'GoPay',
      total: 120000,
      status: 'active',
    );

    final payload = TicketCodec.encode(ticket);
    final decoded = TicketCodec.decode(payload);
    expect(decoded?.code, 'CGTEST123');
    expect(decoded?.seatLabel, 'B4, B5');

    final first = store.validateTicket(payload);
    expect(first.verdict, TicketVerdict.valid);
    expect(store.ticketByCode('CGTEST123')?.isValidated, isTrue);

    final second = store.validateTicket(payload);
    expect(second.verdict, TicketVerdict.alreadyUsed);

    // Re-sending the ticket from the customer app must not reactivate it.
    final resent = store.importExternalTicket(ticket);
    expect(resent.isValidated, isTrue);
  });
}
