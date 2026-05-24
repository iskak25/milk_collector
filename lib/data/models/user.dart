enum UserRole { collector, admin }

class AppUser {
  const AppUser({
    required this.id,
    required this.login,
    required this.name,
    required this.role,
    this.pin,
    this.googleId,
    this.email,
  });

  final int id;
  final String login;
  final String name;
  final UserRole role;
  final String? pin;
  final String? googleId;
  final String? email;

  bool get isAdmin => role == UserRole.admin;
  bool get isGoogleAccount => googleId != null && googleId!.isNotEmpty;

  factory AppUser.fromMap(Map<String, Object?> map) {
    return AppUser(
      id: map['id'] as int,
      login: map['login'] as String,
      name: map['name'] as String,
      role: (map['role'] as String) == 'admin'
          ? UserRole.admin
          : UserRole.collector,
      pin: map['pin'] as String?,
      googleId: map['google_id'] as String?,
      email: map['email'] as String?,
    );
  }
}
