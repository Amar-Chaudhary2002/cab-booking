/// Lifecycle shared by every bloc and cubit state.
///
/// * [initial]: nothing requested yet.
/// * [loading]: a request (load or submit) is in flight.
/// * [success]: the request finished and there is data to show.
/// * [empty]: the request finished but returned no items.
/// * [failure]: the request failed; the state carries the `Failure`, which
///   holds the HTTP `statusCode` when the server answered.
enum StateStatus { initial, loading, success, empty, failure }

extension StateStatusX on StateStatus {
  bool get isInitial => this == StateStatus.initial;
  bool get isLoading => this == StateStatus.loading;
  bool get isSuccess => this == StateStatus.success;
  bool get isEmpty => this == StateStatus.empty;
  bool get isFailure => this == StateStatus.failure;

  /// Finished, with or without items.
  bool get hasLoaded => isSuccess || isEmpty;
}
