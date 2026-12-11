import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/theme_preference.dart';
import '../../domain/usecases/theme_preference_usecases.dart';

part 'theme_state.dart';

/// App-wide appearance. Lives above `MaterialApp`.
class ThemeCubit extends Cubit<ThemeState> {
  ThemeCubit({
    required GetThemePreference getThemePreference,
    required SaveThemePreference saveThemePreference,
  }) : _save = saveThemePreference,
       super(ThemeState(preference: getThemePreference()));

  final SaveThemePreference _save;

  Future<void> setPreference(ThemePreference preference) async {
    if (preference == state.preference) return;
    // Apply immediately; persistence happens in the background.
    emit(ThemeState(preference: preference));
    final result = await _save(preference);
    result.fold(
      (failure) => emit(ThemeState(preference: preference, failure: failure)),
      (_) {},
    );
  }
}
