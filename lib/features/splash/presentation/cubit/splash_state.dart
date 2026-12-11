part of 'splash_cubit.dart';

enum SplashDestination { onboarding, login, home }

class SplashState extends Equatable {
  const SplashState({this.destination, this.session});

  /// Null while start-up checks are running.
  final SplashDestination? destination;
  final Session? session;

  @override
  List<Object?> get props => [destination, session];
}
