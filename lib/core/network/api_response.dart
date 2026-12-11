import 'status_code.dart';

/// A successful (2xx) HTTP response: the status code plus the decoded body.
///
/// Data sources check the exact code they expect:
///
/// ```dart
/// if (response.statusCode == StatusCode.created) { ... }
/// ```
class ApiResponse<T> {
  const ApiResponse({required this.statusCode, required this.data});

  final int statusCode;
  final T data;

  bool get isOk => statusCode == StatusCode.ok;
  bool get isCreated => statusCode == StatusCode.created;
  bool get isNoContent => statusCode == StatusCode.noContent;
}
