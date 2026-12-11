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
import '../../../authentication/presentation/cubit/auth_session_cubit.dart';
import '../../../authentication/presentation/widgets/auth_scaffold.dart';
import '../../../authentication/presentation/widgets/password_field.dart';
import '../cubit/driver_register_cubit.dart';

class DriverRegisterPage extends StatefulWidget {
  const DriverRegisterPage({super.key});

  @override
  State<DriverRegisterPage> createState() => _DriverRegisterPageState();
}

class _DriverRegisterPageState extends State<DriverRegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _license = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    for (final c in [_fullName, _email, _phone, _license, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.hideKeyboard();
    context.read<DriverRegisterCubit>().submit(
      fullName: _fullName.text,
      email: _email.text,
      phone: _phone.text,
      password: _password.text,
      licenseNumber: _license.text,
    );
  }

  void _goToLogin() => context.goNamed(
    AppRoutes.login.name,
    queryParameters: {'email': _email.text.trim()},
  );

  void _onStateChanged(BuildContext context, DriverRegisterState state) {
    switch (state.status) {
      case StateStatus.success when state.user != null:
        // 201 + signed in: the router opens the driver section.
        context.read<AuthSessionCubit>().signedIn(state.user!);
      case StateStatus.success:
        context.showAppSnackBar(
          'Driver account created. Please sign in.',
          tone: SnackBarTone.success,
        );
        _goToLogin();
      case StateStatus.failure when state.failure?.isConflict ?? false:
        // 409: email or phone already registered.
        context.showAppSnackBar(
          state.errorMessage!,
          tone: SnackBarTone.error,
          actionLabel: 'Sign in',
          onAction: _goToLogin,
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
    return BlocConsumer<DriverRegisterCubit, DriverRegisterState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: _onStateChanged,
      builder: (context, state) {
        final cubit = context.read<DriverRegisterCubit>();
        final submitting = state.isSubmitting;

        Widget field({
          required TextEditingController controller,
          required String apiField,
          required String label,
          required IconData icon,
          FormFieldValidator<String>? validator,
          TextInputType? keyboardType,
          TextCapitalization capitalization = TextCapitalization.none,
          List<TextInputFormatter>? formatters,
          int? maxLength,
          Iterable<String>? autofill,
        }) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: AppTextField(
            controller: controller,
            label: label,
            prefixIcon: icon,
            keyboardType: keyboardType,
            textCapitalization: capitalization,
            textInputAction: TextInputAction.next,
            inputFormatters: formatters,
            maxLength: maxLength,
            autofillHints: autofill,
            enabled: !submitting,
            validator: validator,
            errorText: state.fieldErrors[apiField],
            onChanged: (_) => cubit.clearFieldError(apiField),
          ),
        );

        return AuthScaffold(
          showBack: false,
          title: 'Drive with Ryvo',
          subtitle: const Text(
            'Create your driver account. After signing up, upload your '
            'documents and vehicle for approval.',
          ),
          body: Form(
            key: _formKey,
            child: AutofillGroup(
              child: Column(
                children: [
                  field(
                    controller: _fullName,
                    apiField: 'full_name',
                    label: 'Full name',
                    icon: Icons.badge_outlined,
                    capitalization: TextCapitalization.words,
                    validator: Validators.fullName,
                    autofill: const [AutofillHints.name],
                  ),
                  field(
                    controller: _email,
                    apiField: 'email',
                    label: 'Email',
                    icon: Icons.mail_outline_rounded,
                    keyboardType: TextInputType.emailAddress,
                    validator: Validators.email,
                    autofill: const [AutofillHints.email],
                  ),
                  field(
                    controller: _phone,
                    apiField: 'phone',
                    label: 'Mobile number',
                    icon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    formatters: [FilteringTextInputFormatter.digitsOnly],
                    maxLength: 10,
                    validator: Validators.phoneNumber,
                    autofill: const [AutofillHints.telephoneNumberNational],
                  ),
                  field(
                    controller: _license,
                    apiField: 'license_number',
                    label: 'Driving licence number',
                    icon: Icons.credit_card_outlined,
                    capitalization: TextCapitalization.characters,
                    maxLength: 100,
                    validator: Validators.licenseNumber,
                  ),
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
            label: 'Create driver account',
            isLoading: submitting,
            onPressed: _submit,
          ),
          footer: AuthSwitchLink(
            question: 'Already have an account?',
            action: 'Sign in',
            onTap: submitting ? null : _goToLogin,
          ),
        );
      },
    );
  }
}
