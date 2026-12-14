import 'package:flutter_test/flutter_test.dart';

import 'package:cinego_admin/src/format.dart';
import 'package:cinego_admin/src/models.dart';

void main() {
  test('rupiah formats Indonesian currency', () {
    expect(rupiah(60000), 'Rp 60.000');
  });

  test('studio labels match expected values', () {
    expect(Studio.reguler.label, 'Reguler 2D');
    expect(Studio.imax.label, 'IMAX 2D');
    expect(Studio.premier.label, 'Velvet / Premier');
  });
}
