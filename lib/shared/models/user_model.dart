import '../entities/app_user.dart';

/// User object returned by `/auth/register` and inside `/auth/login`:
///
/// ```json
/// {
///   "id": 11,
///   "full_name": "test",
///   "email": "test@example.com",
///   "phone": "7049820851",
///   "role": "customer",
///   "is_active": true,
///   "created_at": "2026-12-10T09:33:34.419808"
/// }
/// ```
class UserModel {
  const UserModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.role,
    required this.isActive,
    this.createdAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: (json['id'] as num).toInt(),
    fullName: json['full_name'] as String? ?? '',
    email: json['email'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
    role: json['role'] as String? ?? 'customer',
    isActive: json['is_active'] as bool? ?? true,
    createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
  );

  final int id;
  final String fullName;
  final String email;
  final String phone;
  final String role;
  final bool isActive;
  final DateTime? createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'full_name': fullName,
    'email': email,
    'phone': phone,
    'role': role,
    'is_active': isActive,
    'created_at': createdAt?.toIso8601String(),
  };

  AppUser toEntity() => AppUser(
    id: id,
    fullName: fullName,
    email: email,
    phone: phone,
    role: role,
    isActive: isActive,
    createdAt: createdAt,
  );
}
