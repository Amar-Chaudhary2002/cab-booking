part of 'theme_cubit.dart';

class ThemeState extends Equatable {
  const ThemeState({required this.preference, this.failure});

  final ThemePreference preference;

  /// Set when persisting failed; the in-memory choice still applies.
  final Failure? failure;

  /// User-facing text of [failure]; its HTTP code is `failure.statusCode`.
  String? get errorMessage => failure?.message;

  ThemeMode get themeMode => switch (preference) {
    ThemePreference.system => ThemeMode.system,
    ThemePreference.light => ThemeMode.light,
    ThemePreference.dark => ThemeMode.dark,
  };

  @override
  List<Object?> get props => [preference, failure];
}
