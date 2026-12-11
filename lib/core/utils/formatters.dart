import 'package:intl/intl.dart';

/// Display formatting. Locale is fixed to en_IN for now; switch to the user's
/// locale when translations are added.
abstract final class Formatters {
  static final NumberFormat _currency = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );
  static final NumberFormat _currencyPrecise = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  /// `₹1,250` (whole rupees) or `₹1,250.50` when [precise].
  static String currency(num amount, {bool precise = false}) =>
      (precise ? _currencyPrecise : _currency).format(amount);

  /// `850 m`, `4.2 km`, `32 km`.
  static String distance(double km) {
    if (km < 1) return '${(km * 1000).round()} m';
    if (km < 10) return '${km.toStringAsFixed(1)} km';
    return '${km.round()} km';
  }

  /// `4 min`, `1 hr 5 min`.
  static String duration(int minutes) {
    if (minutes < 60) return '$minutes min';
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    return rest == 0 ? '$hours hr' : '$hours hr $rest min';
  }

  static String greeting(DateTime now) {
    final hour = now.hour;
    if (hour < 5) return 'Good evening';
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  /// `Today, 4:05 PM`, `Yesterday, 9:12 AM`, `3 Dec, 6:40 PM`, `3 Dec 2025`.
  static String relativeDateTime(DateTime value, {DateTime? now}) {
    final local = value.toLocal();
    final reference = (now ?? DateTime.now()).toLocal();
    final today = DateTime(reference.year, reference.month, reference.day);
    final day = DateTime(local.year, local.month, local.day);
    final time = DateFormat('h:mm a').format(local);
    final difference = today.difference(day).inDays;

    if (difference == 0) return 'Today, $time';
    if (difference == 1) return 'Yesterday, $time';
    if (local.year == reference.year) {
      return '${DateFormat('d MMM').format(local)}, $time';
    }
    return DateFormat('d MMM yyyy').format(local);
  }

  /// Short relative age for feeds: `now`, `5m`, `3h`, `2d`, `3 Dec`.
  static String age(DateTime value, {DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(value);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inHours < 1) return '${diff.inMinutes}m';
    if (diff.inDays < 1) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return DateFormat('d MMM').format(value.toLocal());
  }

  /// `4:05 PM`.
  static String time(DateTime value) =>
      DateFormat('h:mm a').format(value.toLocal());

  /// `Wed, 3 Dec 2025 · 6:40 PM`.
  static String fullDateTime(DateTime value) =>
      DateFormat("EEE, d MMM yyyy '·' h:mm a").format(value.toLocal());
}
