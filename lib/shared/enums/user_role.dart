/// `role` of the API user. One login serves every role; the role decides
/// which section of the app opens.
enum UserRole {
  customer,
  driver,
  admin;

  /// Unknown roles fall back to [customer], the least privileged section.
  static UserRole parse(String? value) => switch (value?.toLowerCase()) {
    'driver' => UserRole.driver,
    'admin' => UserRole.admin,
    _ => UserRole.customer,
  };
}
