import 'package:cinego_customer/src/models.dart';
import 'package:cinego_customer/src/ticket_codec.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('signed QR payload can be decoded and tampering is rejected', () {
    final ticket = Ticket(
      code: 'CGTEST456',
      customerId: 7,
      customerName: 'Sari',
      title: 'Film Uji',
      poster: '',
      datetime: '2 Des 2026 • 20:30',
      format: 'IMAX 2D',
      seats: const ['C7'],
      method: 'OVO',
      total: 85000,
      status: 'active',
    );

    final payload = TicketCodec.encode(ticket);
    expect(TicketCodec.codeFrom(payload), 'CGTEST456');
    expect(TicketCodec.decode(payload)?.seatLabel, 'C7');
    expect(TicketCodec.decode('${payload}x'), isNull);
    expect(TicketCodec.decode('CGPLAIN123'), isNull);
  });
}
