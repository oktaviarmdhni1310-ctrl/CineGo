import 'package:cinego_admin/src/models.dart';
import 'package:cinego_admin/src/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('registered customer is imported without duplicates', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();
    final before = store.customers.length;

    final customer = Customer(
      id: 987654321,
      name: 'Pelanggan Baru',
      email: 'baru@cinego.id',
      phone: '081234567899',
      password: 'rahasia',
    );
    final saved = store.importExternalCustomer(customer);
    expect(saved.email, 'baru@cinego.id');
    expect(store.customers, hasLength(before + 1));

    final duplicate = Customer(
      id: 555555555,
      name: 'Pelanggan Baru',
      email: 'BARU@CINEGO.ID',
      phone: '081234567899',
      password: 'rahasia',
    );
    store.importExternalCustomer(duplicate);
    expect(store.customers, hasLength(before + 1));
  });

  test('manual ticket code validates with separators and only once', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load();

    final ticket = Ticket(
      code: 'CGV6119061146',
      customerId: 1,
      customerName: 'Febrian',
      title: 'Seporsi Mie Ayam Sebelum Mati',
      poster: '',
      datetime: '26 Nov 2026 • 12:15',
      format: 'Reguler 2D',
      seats: const ['C5', 'C6'],
      method: 'OVO',
      total: 120000,
      status: 'active',
    );
    store.importExternalTicket(ticket);

    final first = store.validateTicket(' cgv-6119 061146 ');
    expect(first.verdict, TicketVerdict.valid);
    expect(first.code, 'CGV6119061146');

    final second = store.validateTicket('CGV6119061146');
    expect(second.verdict, TicketVerdict.alreadyUsed);
  });
}
