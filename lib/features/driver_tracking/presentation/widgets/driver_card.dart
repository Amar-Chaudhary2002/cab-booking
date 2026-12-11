import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_dimensions.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../shared/entities/driver.dart';
import '../../../../shared/widgets/app_avatar.dart';
import '../../../../shared/widgets/app_bottom_sheet.dart';

/// Driver photo (or initials), name, rating, vehicle and contact actions.
///
/// Calls and messages are simulated: nothing is dialled or sent.
class DriverCard extends StatelessWidget {
  const DriverCard({required this.driver, super.key, this.showActions = true});

  final Driver driver;
  final bool showActions;

  @override
  Widget build(BuildContext context) {
    final vehicle = driver.vehicle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            AppAvatar(
              name: driver.name,
              imageUrl: driver.photoUrl,
              size: AppSizes.avatarMd + 8,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(driver.name, style: context.textTheme.titleMedium),
                  Row(
                    children: [
                      Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: Colors.amber.shade600,
                      ),
                      const SizedBox(width: 2),
                      Flexible(
                        child: Text(
                          '${driver.rating.toStringAsFixed(1)} · '
                          '${driver.totalTrips} trips',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${vehicle.color} ${vehicle.model}',
                    style: context.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                border: Border.all(color: context.colors.outline),
                borderRadius: AppRadius.smAll,
              ),
              child: Text(
                vehicle.plateNumber,
                style: context.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
        if (showActions) ...[
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _call(context),
                  icon: const Icon(Icons.call_outlined),
                  label: const Text('Call'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _message(context),
                  icon: const Icon(Icons.chat_bubble_outline_rounded),
                  label: const Text('Message'),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Future<void> _call(BuildContext context) => showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.call_rounded),
      title: Text('Call ${driver.name.split(' ').first}'),
      content: Text(
        'Calls go through a masked number (${driver.phoneNumber}) so neither '
        'of you sees the other\'s real number.\n\nThis is a demo: no call '
        'will be placed.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );

  Future<void> _message(BuildContext context) async {
    const quickReplies = [
      "I'm at the pickup point",
      'Please wait 2 minutes',
      "I'm wearing a blue shirt",
      'Call me when you arrive',
    ];
    final sent = await AppBottomSheet.show<String>(
      context: context,
      title: 'Message ${driver.name.split(' ').first}',
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final reply in quickReplies)
            ListTile(
              leading: const Icon(Icons.send_rounded),
              title: Text(reply),
              onTap: () => Navigator.of(sheetContext).pop(reply),
            ),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
    if (sent != null && context.mounted) {
      context.showAppSnackBar('Message sent (demo): "$sent"');
    }
  }
}
