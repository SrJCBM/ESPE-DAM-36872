import '../entities/failure.dart';
import '../repositories/auth_repository.dart';

/// Reglas de los datos de acceso, compartidas por formularios y casos de uso.
abstract final class CredentialRules {
  static final _email = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');

  static String? name(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Escribe tu nombre';
    if (text.length < 3) return 'Usa al menos 3 caracteres';
    if (text.length > 60) return 'Usa 60 caracteres como máximo';
    return null;
  }

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Escribe tu correo';
    if (!_email.hasMatch(text)) return 'Revisa el formato del correo';
    return null;
  }

  static String? password(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Escribe tu contraseña';
    if (text.length < 8) return 'Usa al menos 8 caracteres';
    if (!text.contains(RegExp(r'[A-Za-z]')) || !text.contains(RegExp(r'\d'))) {
      return 'Combina letras y números';
    }
    return null;
  }
}

class SignIn {
  const SignIn(this._repository);

  final AuthRepository _repository;

  Future<void> call({required String email, required String password}) {
    final error =
        CredentialRules.email(email) ??
        (password.isEmpty ? 'Escribe tu contraseña' : null);
    if (error != null) throw Failure(error);
    return _repository.signIn(email: email.trim(), password: password);
  }
}

class SignUp {
  const SignUp(this._repository);

  final AuthRepository _repository;

  Future<void> call({
    required String name,
    required String email,
    required String password,
  }) {
    final error =
        CredentialRules.name(name) ??
        CredentialRules.email(email) ??
        CredentialRules.password(password);
    if (error != null) throw Failure(error);
    return _repository.signUp(
      name: name.trim(),
      email: email.trim(),
      password: password,
    );
  }
}

class ResetPassword {
  const ResetPassword(this._repository);

  final AuthRepository _repository;

  Future<void> call(String email) {
    final error = CredentialRules.email(email);
    if (error != null) throw Failure(error);
    return _repository.sendPasswordReset(email.trim());
  }
}
