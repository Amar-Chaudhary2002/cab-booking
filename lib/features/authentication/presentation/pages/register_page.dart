import 'package:flutter/services.dart';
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
import '../cubit/register_cubit.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/password_field.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _fullName.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.hideKeyboard();
    context.read<RegisterCubit>().submit(
      fullName: _fullName.text,
      email: _email.text,
      phone: _phone.text,
      password: _password.text,
    );
  }

  void _onStateChanged(BuildContext context, RegisterState state) {
    switch (state.status) {
      case StateStatus.success when state.user != null:
        // Signed in automatically: the router guard opens home.
        context.read<AuthSessionCubit>().signedIn(state.user!);
      case StateStatus.success:
        // Account exists but the automatic sign-in failed: sign in manually.
        context.showAppSnackBar(
          'Account created. Please sign in.',
          tone: SnackBarTone.success,
        );
        context.goNamed(
          AppRoutes.login.name,
          queryParameters: {'email': _email.text.trim()},
        );
      case StateStatus.failure when state.failure?.isConflict ?? false:
        // 409: the email or phone is already registered.
        context.showAppSnackBar(
          state.errorMessage!,
          tone: SnackBarTone.error,
          actionLabel: 'Sign in',
          onAction: () => context.goNamed(
            AppRoutes.login.name,
            queryParameters: {'email': _email.text.trim()},
          ),
        );
      case StateStatus.failure
          when state.fieldErrors.isEmpty && state.errorMessage != null:
        context.showAppSnackBar(state.errorMessage!, tone: SnackBarTone.error);
      case _:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RegisterCubit, RegisterState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: _onStateChanged,
      builder: (context, state) {
        final cubit = context.read<RegisterCubit>();
        final submitting = state.isSubmitting;

        return AuthScaffold(
          showBack: false,
          title: 'Create your account',
          subtitle: const Text('It only takes a minute.'),
          body: Form(
            key: _formKey,
            child: AutofillGroup(
              child: Column(
                children: [
                  AppTextField(
                    controller: _fullName,
                    label: 'Full name',
                    prefixIcon: Icons.badge_outlined,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    enabled: !submitting,
                    validator: Validators.fullName,
                    errorText: state.fieldErrors['full_name'],
                    onChanged: (_) => cubit.clearFieldError('full_name'),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    controller: _email,
                    label: 'Email',
                    prefixIcon: Icons.mail_outline_rounded,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    enabled: !submitting,
                    validator: Validators.email,
                    errorText: state.fieldErrors['email'],
                    onChanged: (_) => cubit.clearFieldError('email'),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    controller: _phone,
                    label: 'Mobile number',
                    prefixIcon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [
                      AutofillHints.telephoneNumberNational,
                    ],
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    maxLength: 10,
                    enabled: !submitting,
                    validator: Validators.phoneNumber,
                    errorText: state.fieldErrors['phone'],
                    onChanged: (_) => cubit.clearFieldError('phone'),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  PasswordField(
                    controller: _password,
                    isNewPassword: true,
                    enabled: !submitting,
                    validator: Validators.password,
                    errorText: state.fieldErrors['password'],
                    onChanged: (_) => cubit.clearFieldError('password'),
                    onSubmitted: (_) => _submit(),
                  ),
                ],
              ),
            ),
          ),
          action: AppButton(
            label: 'Create account',
            isLoading: submitting,
            onPressed: _submit,
          ),
          footer: AuthSwitchLink(
            question: 'Already have an account?',
            action: 'Sign in',
            onTap: submitting
                ? null
                : () => context.goNamed(AppRoutes.login.name),
          ),
        );
      },
    );
  }
}
