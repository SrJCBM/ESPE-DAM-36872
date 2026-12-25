import '../entities/app_user.dart';

abstract interface class AuthRepository {
  /// Emite el usuario activo, o `null` cuando no hay sesión.
  Stream<AppUser?> watchUser();

  Future<void> signIn({required String email, required String password});

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  });

  Future<void> sendPasswordReset(String email);

  Future<void> signOut();
}
