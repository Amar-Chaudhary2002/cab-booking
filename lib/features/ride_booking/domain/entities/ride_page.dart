import 'package:equatable/equatable.dart';

import '../../../../shared/entities/ride.dart';

enum RideHistoryFilter { completed, cancelled }

class RidePage extends Equatable {
  const RidePage({
    required this.items,
    required this.page,
    required this.hasMore,
  });

  final List<Ride> items;
  final int page;
  final bool hasMore;

  @override
  List<Object?> get props => [items, page, hasMore];
}

/// Reasons offered when the passenger cancels.
abstract final class CancellationReasons {
  static const List<String> all = [
    'Driver is taking too long',
    'Driver asked me to cancel',
    'Changed my plans',
    'Booked by mistake',
    'Found another ride',
  ];
}
