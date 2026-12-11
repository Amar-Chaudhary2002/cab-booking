import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../cubit/auth_session_cubit.dart';

/// App bar action that confirms, then signs out (revokes the refresh token
/// on the server and clears the device session).
class LogoutButton extends StatelessWidget {
  const LogoutButton({super.key});

  Future<void> _confirm(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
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
    if ((confirmed ?? false) && context.mounted) {
      await context.read<AuthSessionCubit>().logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final signingOut = context.select(
      (AuthSessionCubit c) => c.state.isSigningOut,
    );
    return IconButton(
      tooltip: 'Log out',
      icon: const Icon(Icons.logout_rounded),
      onPressed: signingOut ? null : () => _confirm(context),
    );
  }
}
