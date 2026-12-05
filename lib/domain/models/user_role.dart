/// Strictly scoped citizen roles for UZHAVAN360.
/// A single user can enable multiple roles and switch without re-login.
enum UserRole {
  trader('trader', 'role_trader'),
  owner('owner', 'role_owner'),
  worker('worker', 'role_worker');

  final String code;
  final String translationKey;

  const UserRole(this.code, this.translationKey);

  static UserRole fromCode(String code) {
    return UserRole.values.firstWhere(
      (r) => r.code == code,
      orElse: () => UserRole.worker,
    );
  }
}
