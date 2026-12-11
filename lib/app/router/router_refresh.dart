import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Adapts a stream to the [Listenable] GoRouter's `refreshListenable` needs,
/// so route guards re-run whenever the stream emits.
class StreamRefreshListenable extends ChangeNotifier {
  StreamRefreshListenable(Stream<Object?> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
