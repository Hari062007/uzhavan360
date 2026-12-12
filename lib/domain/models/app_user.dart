import 'user_role.dart';

/// Represents a registered UZHAVAN360 user profile (`users` + `user_roles`).
class AppUser {
  final String id;
  final String fullName;
  final int? age;
  final String? phoneNumber;
  final String? email;
  final String? avatarUrl;
  final String country;
  final String state;
  final String district;
  final String taluk;
  final String panchayat;
  final String preferredLanguage;
  final List<UserRole> roles;
  final UserRole activeRole;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AppUser({
    required this.id,
    required this.fullName,
    this.age,
    this.phoneNumber,
    this.email,
    this.avatarUrl,
    required this.country,
    required this.state,
    required this.district,
    required this.taluk,
    required this.panchayat,
    this.preferredLanguage = 'ta',
    this.roles = const [],
    this.activeRole = UserRole.worker,
    this.createdAt,
    this.updatedAt,
  });

  factory AppUser.fromJson(Map<String, dynamic> json, {List<UserRole>? roles}) {
    final parsedRoles = roles ??
        ((json['roles'] as List?)
                ?.map((e) => UserRole.fromCode(e.toString()))
                .toList() ??
            const <UserRole>[]);

    return AppUser(
      id: json['id'] as String,
      fullName: (json['full_name'] as String?) ?? '',
      age: json['age'] as int?,
      phoneNumber: json['phone_number'] as String?,
      email: json['email'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      country: (json['country'] as String?) ?? '',
      state: (json['state'] as String?) ?? '',
      district: (json['district'] as String?) ?? '',
      taluk: (json['taluk'] as String?) ?? '',
      panchayat: (json['panchayat'] as String?) ?? '',
      preferredLanguage: (json['preferred_language'] as String?) ?? 'ta',
      roles: parsedRoles,
      activeRole: parsedRoles.isNotEmpty ? parsedRoles.first : UserRole.worker,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'age': age,
      'phone_number': phoneNumber,
      'email': email,
      'avatar_url': avatarUrl,
      'country': country,
      'state': state,
      'district': district,
      'taluk': taluk,
      'panchayat': panchayat,
      'preferred_language': preferredLanguage,
    };
  }

  AppUser copyWith({
    String? fullName,
    int? age,
    String? phoneNumber,
    String? email,
    String? avatarUrl,
    String? country,
    String? state,
    String? district,
    String? taluk,
    String? panchayat,
    String? preferredLanguage,
    List<UserRole>? roles,
    UserRole? activeRole,
  }) {
    return AppUser(
      id: id,
      fullName: fullName ?? this.fullName,
      age: age ?? this.age,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      country: country ?? this.country,
      state: state ?? this.state,
      district: district ?? this.district,
      taluk: taluk ?? this.taluk,
      panchayat: panchayat ?? this.panchayat,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      roles: roles ?? this.roles,
      activeRole: activeRole ?? this.activeRole,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
