import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/utils/stream_utils.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/failure.dart';
import '../../domain/repositories/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, this._firestore);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _profile(String id) =>
      _firestore.collection('users').doc(id);

  @override
  Stream<AppUser?> watchUser() => _auth.authStateChanges().switchMap((user) {
    if (user == null) return Stream<AppUser?>.value(null);
    return _profile(user.uid).snapshots().map<AppUser?>((snapshot) {
      final data = snapshot.data();
      return AppUser(
        id: user.uid,
        name:
            data?['name'] as String? ??
            user.displayName ??
            user.email?.split('@').first ??
            'Ciudadano',
        email: user.email ?? '',
        role: data?['role'] == UserRole.administrador.name
            ? UserRole.administrador
            : UserRole.ciudadano,
      );
    });
  });

  @override
  Future<void> signIn({required String email, required String password}) =>
      _guard(() async {
        final credential = await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        // Repara el perfil si el registro se cortó antes de crearlo.
        final user = credential.user!;
        final profile = await _profile(user.uid).get();
        if (!profile.exists) {
          await _createProfile(
            user,
            user.displayName ?? email.split('@').first,
          );
        }
      });

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) => _guard(() async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await credential.user!.updateDisplayName(name);
    await _createProfile(credential.user!, name);
  });

  @override
  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email));

  @override
  Future<void> signOut() => _auth.signOut();

  Future<void> _createProfile(User user, String name) => _profile(user.uid)
      .set({
        'name': name,
        'email': user.email,
        'role': UserRole.ciudadano.name,
        'createdAt': FieldValue.serverTimestamp(),
      });

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (error) {
      throw _translate(error.code);
    } on FirebaseException catch (error) {
      if (error.code == 'unavailable') throw const NetworkFailure();
      throw const Failure('No se pudo completar el perfil. Intenta de nuevo.');
    }
  }

  Failure _translate(String code) => switch (code) {
    'invalid-credential' || 'wrong-password' || 'user-not-found' =>
      const Failure('El correo o la contraseña no coinciden.'),
    'email-already-in-use' => const Failure(
      'Ese correo ya tiene una cuenta. Inicia sesión.',
    ),
    'invalid-email' => const Failure('Revisa el formato del correo.'),
    'weak-password' => const Failure('Elige una contraseña más larga.'),
    'user-disabled' => const Failure('Esta cuenta está desactivada.'),
    'too-many-requests' => const Failure(
      'Demasiados intentos. Espera unos minutos.',
    ),
    'network-request-failed' => const NetworkFailure(),
    _ => const Failure('No se pudo completar el acceso. Intenta de nuevo.'),
  };
}
