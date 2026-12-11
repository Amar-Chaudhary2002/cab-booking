import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_dimensions.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/state/state_status.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../domain/entities/driver_options.dart';
import '../cubit/driver_dashboard_cubit.dart';
import '../cubit/vehicle_register_cubit.dart';

class VehicleRegisterPage extends StatefulWidget {
  const VehicleRegisterPage({super.key});

  @override
  State<VehicleRegisterPage> createState() => _VehicleRegisterPageState();
}

class _VehicleRegisterPageState extends State<VehicleRegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _registration = TextEditingController();
  final _make = TextEditingController();
  final _model = TextEditingController();
  final _color = TextEditingController();
  VehicleCategoryOption? _category;

  @override
  void dispose() {
    for (final c in [_registration, _make, _model, _color]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.hideKeyboard();
    context.read<VehicleRegisterCubit>().submit(
      categoryId: _category!.id,
      registrationNumber: _registration.text,
      make: _make.text,
      model: _model.text,
      color: _color.text,
    );
  }

  void _onStateChanged(BuildContext context, VehicleRegisterState state) {
    switch (state.status) {
      case StateStatus.success:
        // 201 Created.
        context.read<DriverDashboardCubit>().vehicleRegistered(state.vehicle!);
        context.showAppSnackBar(
          'Vehicle submitted for approval',
          tone: SnackBarTone.success,
        );
        context.pop();
      case StateStatus.failure when state.failure?.isConflict ?? false:
        context.showAppSnackBar(state.errorMessage!, tone: SnackBarTone.error);
      case StateStatus.failure
          when state.fieldErrors.isEmpty && state.errorMessage != null:
        context.showAppSnackBar(
          state.failure?.isForbidden ?? false
              ? 'Only driver accounts can register vehicles.'
              : state.errorMessage!,
          tone: SnackBarTone.error,
        );
      case _:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<VehicleRegisterCubit, VehicleRegisterState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: _onStateChanged,
      builder: (context, state) {
        final cubit = context.read<VehicleRegisterCubit>();
        final submitting = state.isSubmitting;

        Widget text(
          TextEditingController controller,
          String apiField,
          String label,
          IconData icon,
          FormFieldValidator<String> validator, {
          TextCapitalization capitalization = TextCapitalization.words,
        }) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: AppTextField(
            controller: controller,
            label: label,
            prefixIcon: icon,
            textCapitalization: capitalization,
            textInputAction: TextInputAction.next,
            enabled: !submitting,
            validator: validator,
            errorText: state.fieldErrors[apiField],
            onChanged: (_) => cubit.clearFieldError(apiField),
          ),
        );

        return Scaffold(
          appBar: AppBar(title: const Text('Register vehicle')),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: AppSpacing.pagePadding,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                  child: DropdownButtonFormField<VehicleCategoryOption>(
                    initialValue: _category,
                    decoration: InputDecoration(
                      labelText: 'Category',
                      errorText: state.fieldErrors['category_id'],
                    ),
                    items: [
                      for (final c in DriverOptions.vehicleCategories)
                        DropdownMenuItem(value: c, child: Text(c.name)),
                    ],
                    validator: (c) => c == null ? 'Choose a category' : null,
                    onChanged: submitting
                        ? null
                        : (c) {
                            setState(() => _category = c);
                            cubit.clearFieldError('category_id');
                          },
                  ),
                ),
                text(
                  _registration,
                  'registration_number',
                  'Registration number',
                  Icons.pin_outlined,
                  Validators.registrationNumber,
                  capitalization: TextCapitalization.characters,
                ),
                text(
                  _make,
                  'make',
                  'Make (e.g. Maruti Suzuki)',
                  Icons.factory_outlined,
                  (v) => Validators.requiredText(v, 'make'),
                ),
                text(
                  _model,
                  'model',
                  'Model (e.g. Dzire)',
                  Icons.directions_car_outlined,
                  (v) => Validators.requiredText(v, 'model'),
                ),
                text(
                  _color,
                  'color',
                  'Colour',
                  Icons.palette_outlined,
                  (v) => Validators.requiredText(v, 'colour'),
                ),
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: AppSpacing.pagePadding,
              child: AppButton(
                label: 'Submit for approval',
                isLoading: submitting,
                onPressed: _submit,
              ),
            ),
          ),
        );
      },
    );
  }
}
