import 'package:flutter/widgets.dart';

import 'store.dart';

/// Exposes the [AppStore] to the widget tree and rebuilds dependents whenever
/// the store notifies a change.
class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child})
    : super(notifier: store);

  static AppStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<StoreScope>();
    assert(scope != null, 'StoreScope is missing above this context');
    return scope!.notifier!;
  }

  /// Reads the store without subscribing to updates (event handlers).
  static AppStore read(BuildContext context) {
    final element = context
        .getElementForInheritedWidgetOfExactType<StoreScope>();
    assert(element != null, 'StoreScope is missing above this context');
    return (element!.widget as StoreScope).notifier!;
  }
}
