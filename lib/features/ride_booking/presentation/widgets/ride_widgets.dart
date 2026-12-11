import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_dimensions.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/entities/place.dart';
import '../../../../shared/entities/ride.dart';
import '../../../../shared/enums/ride_status.dart';

/// Itemised fare. Zero-value lines (no surge, no discount) are hidden.
class FareBreakdownView extends StatelessWidget {
  const FareBreakdownView({required this.fare, super.key, this.totalLabel});

  final FareBreakdown fare;
  final String? totalLabel;

  @override
  Widget build(BuildContext context) {
    Widget line(String label, double amount, {bool negative = false}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            children: [
              Expanded(child: Text(label, style: context.textTheme.bodyMedium)),
              Text(
                '${negative ? '−' : ''}'
                '${Formatters.currency(amount, precise: true)}',
                style: context.textTheme.bodyMedium,
              ),
            ],
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        line('Base fare', fare.baseFare),
        line('Distance', fare.distanceFare),
        line('Time', fare.timeFare),
        if (fare.surgeCharge > 0) line('High demand', fare.surgeCharge),
        line('Booking fee', fare.bookingFee),
        line('Taxes (GST)', fare.taxes),
        if (fare.discount > 0) line('Discount', fare.discount, negative: true),
        const Divider(height: AppSpacing.xl),
        Row(
          children: [
            Expanded(
              child: Text(
                totalLabel ?? 'Total',
                style: context.textTheme.titleMedium,
              ),
            ),
            Text(
              Formatters.currency(fare.total),
              style: context.textTheme.titleMedium,
            ),
          ],
        ),
      ],
    );
  }
}

/// Pickup → destination, as two connected rows.
class RouteSummary extends StatelessWidget {
  const RouteSummary({
    required this.pickup,
    required this.destination,
    super.key,
    this.pickupTime,
    this.dropTime,
  });

  final Place pickup;
  final Place destination;
  final String? pickupTime;
  final String? dropTime;

  @override
  Widget build(BuildContext context) {
    Widget row(Widget marker, Place place, String? time) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(top: 4), child: marker),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(place.name, style: context.textTheme.titleSmall),
              Text(
                place.address,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        if (time != null) Text(time, style: context.textTheme.labelMedium),
      ],
    );

    return Column(
      children: [
        row(
          Icon(Icons.circle, size: 12, color: context.semanticColors.success),
          pickup,
          pickupTime,
        ),
        Padding(
          padding: const EdgeInsets.only(left: 5),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: 2,
              height: 18,
              color: context.colors.outlineVariant,
            ),
          ),
        ),
        row(
          Icon(Icons.square_rounded, size: 12, color: context.colors.onSurface),
          destination,
          dropTime,
        ),
      ],
    );
  }
}

extension RideStatusLabel on RideStatus {
  String get label => switch (this) {
    RideStatus.requested => 'Requested',
    RideStatus.searching => 'Finding a driver',
    RideStatus.driverAssigned => 'Driver assigned',
    RideStatus.driverArriving => 'Driver on the way',
    RideStatus.driverArrived => 'Driver has arrived',
    RideStatus.rideStarted => 'On trip',
    RideStatus.rideCompleted => 'Completed',
    RideStatus.rideCancelled => 'Cancelled',
    RideStatus.driverNotFound => 'No driver found',
  };
}

class RideStatusChip extends StatelessWidget {
  const RideStatusChip(this.status, {super.key});

  final RideStatus status;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final (bg, fg) = switch (status) {
      RideStatus.rideCompleted => (semantic.successContainer, semantic.success),
      RideStatus.rideCancelled || RideStatus.driverNotFound => (
        context.colors.errorContainer,
        context.colors.error,
      ),
      _ => (context.colors.primaryContainer, context.colors.primary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        status.label,
        style: context.textTheme.labelSmall?.copyWith(color: fg),
      ),
    );
  }
}

/// Tappable 1–5 star rating.
class StarRatingInput extends StatelessWidget {
  const StarRatingInput({
    required this.value,
    required this.onChanged,
    super.key,
    this.size = 40,
  });

  final int value;
  final ValueChanged<int>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var star = 1; star <= 5; star++)
          IconButton(
            tooltip: '$star star${star > 1 ? 's' : ''}',
            iconSize: size,
            onPressed: onChanged == null ? null : () => onChanged!(star),
            icon: Icon(
              star <= value ? Icons.star_rounded : Icons.star_outline_rounded,
              color: star <= value
                  ? Colors.amber.shade600
                  : context.colors.outline,
            ),
          ),
      ],
    );
  }
}
