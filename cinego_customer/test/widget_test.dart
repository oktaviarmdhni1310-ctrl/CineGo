import 'package:flutter_test/flutter_test.dart';
import 'package:cinego_customer/src/format.dart';

void main() {
  test('rupiah formats', () {
    expect(rupiah(60000), 'Rp 60.000');
  });
}
