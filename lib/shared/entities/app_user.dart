import 'package:equatable/equatable.dart';

import '../enums/user_role.dart';

export '../enums/user_role.dart';

/// The signed-in user: a customer, driver or admin (see [userRole]).
class AppUser extends Equatable {
  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    this.role = 'customer',
    this.isActive = true,
    this.createdAt,
  });

  final int id;
  final String fullName;
  final String email;
  final String phone;
  final String role;
  final bool isActive;
  final DateTime? createdAt;

  UserRole get userRole => UserRole.parse(role);

  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  @override
  List<Object?> get props => [
    id,
    fullName,
    email,
    phone,
    role,
    isActive,
    createdAt,
  ];
}
