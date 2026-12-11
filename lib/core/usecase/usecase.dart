import 'package:equatable/equatable.dart';

/// A single application action. Use cases are pure Dart and depend only on
/// repository contracts. They return the value or throw a `Failure`.
abstract interface class UseCase<T, P> {
  Future<T> call(P params);
}

/// A use case that produces a stream of updates (e.g. ride tracking).
/// Failures arrive as stream errors.
abstract interface class StreamUseCase<T, P> {
  Stream<T> call(P params);
}

final class NoParams extends Equatable {
  const NoParams();

  @override
  List<Object?> get props => const [];
}
