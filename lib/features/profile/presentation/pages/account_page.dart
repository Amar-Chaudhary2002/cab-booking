import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../shared/entities/place.dart';
import '../../../../shared/widgets/app_avatar.dart';
import '../../../../shared/widgets/app_bottom_sheet.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../authentication/presentation/cubit/auth_session_cubit.dart';
import '../../../location/presentation/cubit/places_cubit.dart';
import '../../../location/presentation/pages/location_search_page.dart';
import '../../../location/presentation/widgets/place_tile.dart';
import '../../../notifications/presentation/cubit/notifications_cubit.dart';
import '../../../settings/domain/entities/theme_preference.dart';
import '../../../settings/presentation/cubit/theme_cubit.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  @override
  void initState() {
    super.initState();
    context.read<PlacesCubit>().loadIfNeeded();
    context.read<NotificationsCubit>().loadIfNeeded();
  }

  void _editPlace(LocationSearchTarget target) => context.pushNamed(
    AppRoutes.locationSearch.name,
    queryParameters: {'target': target.name},
  );

  Future<void> _removePlace(SavedPlace place) async {
    final failure = await context.read<PlacesCubit>().deletePlace(place.id);
    if (!mounted) return;
    context.showAppSnackBar(
      failure?.message ?? '${place.label} removed',
      tone: failure == null ? SnackBarTone.neutral : SnackBarTone.error,
    );
  }

  Future<void> _chooseAppearance() => AppBottomSheet.show<void>(
    context: context,
    title: 'Appearance',
    builder: (sheetContext) => BlocProvider.value(
      value: context.read<ThemeCubit>(),
      child: const _AppearanceSheet(),
    ),
  );

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          "You'll need your email or mobile number and password to sign in again.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if ((confirmed ?? false) && mounted) {
      await context.read<AuthSessionCubit>().logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthSessionCubit>().state;
    final places = context.watch<PlacesCubit>().state;
    final unread = context.select(
      (NotificationsCubit c) => c.state.unreadCount,
    );
    final themePreference = context.select(
      (ThemeCubit c) => c.state.preference,
    );
    final user = session.user;

    Widget placeRow(
      String label,
      IconData icon,
      SavedPlace? saved,
      LocationSearchTarget target,
    ) {
      return PlaceTile(
        icon: icon,
        highlight: saved != null,
        title: label,
        subtitle: saved?.place.name ?? 'Add $label address',
        onTap: () => _editPlace(target),
        trailing: saved == null
            ? const Icon(Icons.add_rounded)
            : IconButton(
                tooltip: 'Remove $label',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () => _removePlace(saved),
              ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
        children: [
          Padding(
            padding: AppSpacing.pagePadding,
            child: AppCard(
              child: Row(
                children: [
                  AppAvatar(name: user?.fullName ?? 'You', size: 56),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.fullName ?? '',
                          style: context.textTheme.titleLarge,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          user?.phone ?? '',
                          style: context.textTheme.bodyMedium,
                        ),
                        if (user != null && user.email.isNotEmpty)
                          Text(user.email, style: context.textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SectionLabel('Saved places'),
          placeRow(
            'Home',
            Icons.home_rounded,
            places.home,
            LocationSearchTarget.home,
          ),
          placeRow(
            'Work',
            Icons.work_rounded,
            places.work,
            LocationSearchTarget.work,
          ),
          const SectionLabel('Payments'),
          ListTile(
            leading: const Icon(Icons.credit_card_rounded),
            title: const Text('Payment methods'),
            subtitle: const Text('UPI, cards and cash'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.pushNamed(AppRoutes.paymentMethods.name),
          ),
          ListTile(
            leading: const Icon(Icons.account_balance_wallet_outlined),
            title: const Text('Ryvo Wallet'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.goNamed(AppRoutes.wallet.name),
          ),
          const SectionLabel('Preferences'),
          ListTile(
            leading: const Icon(Icons.notifications_none_rounded),
            title: const Text('Notifications'),
            trailing: unread > 0
                ? Badge(label: Text('$unread'))
                : const Icon(Icons.chevron_right_rounded),
            onTap: () => context.pushNamed(AppRoutes.notifications.name),
          ),
          ListTile(
            leading: const Icon(Icons.dark_mode_outlined),
            title: const Text('Appearance'),
            subtitle: Text(_themeLabel(themePreference)),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: _chooseAppearance,
          ),
          ListTile(
            leading: const Icon(Icons.info_outline_rounded),
            title: const Text('About Ryvo'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => showAboutDialog(
              context: context,
              applicationName: 'Ryvo',
              applicationVersion: '1.0.0',
              applicationLegalese:
                  'Rides, payments and drivers are simulated until their '
                  'APIs are connected.',
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Padding(
            padding: AppSpacing.pagePadding,
            child: AppButton(
              label: 'Log out',
              variant: AppButtonVariant.danger,
              isLoading: session.isSigningOut,
              onPressed: _confirmLogout,
            ),
          ),
        ],
      ),
    );
  }
}

String _themeLabel(ThemePreference preference) => switch (preference) {
  ThemePreference.system => 'Match device',
  ThemePreference.light => 'Light',
  ThemePreference.dark => 'Dark',
};

class _AppearanceSheet extends StatelessWidget {
  const _AppearanceSheet();

  @override
  Widget build(BuildContext context) {
    final current = context.select((ThemeCubit c) => c.state.preference);
    return RadioGroup<ThemePreference>(
      groupValue: current,
      onChanged: (value) {
        if (value == null) return;
        context.read<ThemeCubit>().setPreference(value);
        Navigator.of(context).pop();
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final preference in ThemePreference.values)
            RadioListTile<ThemePreference>(
              value: preference,
              title: Text(_themeLabel(preference)),
            ),
        ],
      ),
    );
  }
}
