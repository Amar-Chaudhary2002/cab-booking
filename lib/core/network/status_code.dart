/// HTTP status codes the app reacts to. Use these instead of magic numbers.
abstract final class StatusCode {
  static const int ok = 200;
  static const int created = 201;
  static const int noContent = 204;

  static const int badRequest = 400;
  static const int unauthorized = 401;
  static const int forbidden = 403;
  static const int notFound = 404;
  static const int conflict = 409;
  static const int unprocessableEntity = 422;
  static const int tooManyRequests = 429;

  static const int internalServerError = 500;
  static const int badGateway = 502;
  static const int serviceUnavailable = 503;

  static bool isSuccess(int? code) => code != null && code >= 200 && code < 300;
  static bool isClientError(int? code) =>
      code != null && code >= 400 && code < 500;
  static bool isServerError(int? code) => code != null && code >= 500;
}
