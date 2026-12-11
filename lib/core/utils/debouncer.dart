import 'dart:async';

/// Runs only the last action scheduled within [duration]. Call [dispose]
/// from the owner's `close`/`dispose`.
class Debouncer {
  Debouncer(this.duration);

  final Duration duration;
  Timer? _timer;

  void run(void Function() action) {
    _timer?.cancel();
    _timer = Timer(duration, action);
  }

  void cancel() => _timer?.cancel();

  void dispose() => cancel();
}
