enum UserRole { ciudadano, administrador }

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.role = UserRole.ciudadano,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;

  bool get isAdmin => role == UserRole.administrador;

  String get initials {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    if (words.isEmpty) return '?';
    return words.take(2).map((word) => word[0].toUpperCase()).join();
  }
}
