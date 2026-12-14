import 'package:flutter/widgets.dart';

import 'store.dart';

class StoreScope extends InheritedNotifier<CustomerStore> {
  const StoreScope({
    super.key,
    required CustomerStore store,
    required super.child,
  }) : super(notifier: store);

  static CustomerStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<StoreScope>();
    assert(scope != null, 'StoreScope not found in widget tree');
    return scope!.notifier!;
  }

  static CustomerStore read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<StoreScope>();
    assert(scope != null, 'StoreScope not found in widget tree');
    return scope!.notifier!;
  }
}
