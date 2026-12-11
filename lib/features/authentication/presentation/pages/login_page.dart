import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/state/state_status.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../cubit/auth_session_cubit.dart';
import '../cubit/login_cubit.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/password_field.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.initialEmailOrPhone});

  /// Pre-fills the first field, e.g. after registration.
  final String? initialEmailOrPhone;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  late final _emailOrPhone = TextEditingController(
    text: widget.initialEmailOrPhone,
  );
  final _password = TextEditingController();

  @override
  void dispose() {
    _emailOrPhone.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.hideKeyboard();
    context.read<LoginCubit>().submit(
      emailOrPhone: _emailOrPhone.text,
      password: _password.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sessionExpired =
        context.read<AuthSessionCubit>().state.signOutReason ==
        SignOutReason.expired;

    return BlocConsumer<LoginCubit, LoginState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        if (state.status == StateStatus.success && state.user != null) {
          // The router guard moves the user to home on this session change.
          context.read<AuthSessionCubit>().signedIn(state.user!);
        } else if (state.status == StateStatus.failure &&
            state.fieldErrors.isEmpty &&
            state.errorMessage != null) {
          context.showAppSnackBar(
            state.errorMessage!,
            tone: SnackBarTone.error,
          );
        }
      },
      builder: (context, state) {
        final cubit = context.read<LoginCubit>();
        final submitting = state.isSubmitting;

        return AuthScaffold(
          showBack: false,
          title: 'Welcome back',
          subtitle: const Text('Riders, drivers and admins all sign in here.'),
          body: Form(
            key: _formKey,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (sessionExpired) ...[
                    const AuthNotice(
                      icon: Icons.lock_clock_outlined,
                      message: 'Your session expired. Please sign in again.',
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  AppTextField(
                    controller: _emailOrPhone,
                    label: 'Email or mobile number',
                    prefixIcon: Icons.person_outline_rounded,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [
                      AutofillHints.email,
                      AutofillHints.telephoneNumberNational,
                    ],
                    enabled: !submitting,
                    validator: Validators.emailOrPhone,
                    errorText: state.fieldErrors['email_or_phone'],
                    onChanged: (_) => cubit.clearFieldError('email_or_phone'),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  PasswordField(
                    controller: _password,
                    enabled: !submitting,
                    validator: (v) =>
                        (v ?? '').isEmpty ? 'Enter your password' : null,
                    errorText: state.fieldErrors['password'],
                    onChanged: (_) => cubit.clearFieldError('password'),
                    onSubmitted: (_) => _submit(),
                  ),
                ],
              ),
            ),
          ),
          action: AppButton(
            label: 'Sign in',
            isLoading: submitting,
            onPressed: _submit,
          ),
          footer: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AuthSwitchLink(
                question: 'New to Ryvo?',
                action: 'Create an account',
                onTap: submitting
                    ? null
                    : () => context.goNamed(AppRoutes.register.name),
              ),
              AuthSwitchLink(
                question: 'Want to drive?',
                action: 'Register as a driver',
                onTap: submitting
                    ? null
                    : () => context.goNamed(AppRoutes.driverRegister.name),
              ),
            ],
          ),
        );
      },
    );
  }
}
