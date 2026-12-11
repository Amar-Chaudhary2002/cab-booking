/// Backend base URL and every REST path in one place.
///
/// Override the base URL without touching code:
/// `flutter run --dart-define=API_BASE_URL=https://your-host/api/v1`
abstract final class ApiEndpoints {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://monoxide-reexamine-washstand.ngrok-free.dev/api/v1',
  );

  // Authentication (same login for customers, drivers and admins)
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String refresh = '/auth/refresh';
  static const String logout = '/auth/logout';

  // Driver
  static const String driverRegister = '/drivers/register';
  static const String driverDocuments = '/drivers/me/documents';
  static const String driverVehicles = '/drivers/me/vehicles';

  // Admin
  static const String adminDrivers = '/admin/drivers';
  static const String adminDocuments = '/admin/documents';
  static const String adminVehicles = '/admin/vehicles';
  static String adminDriverApproval(int driverId) =>
      '/admin/drivers/$driverId/approval';
  static String adminDocumentVerification(int documentId) =>
      '/admin/documents/$documentId/verification';
  static String adminVehicleApproval(int vehicleId) =>
      '/admin/vehicles/$vehicleId/approval';
}
