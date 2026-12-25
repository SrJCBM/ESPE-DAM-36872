import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/app_user.dart';
import '../../domain/entities/failure.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/preferences_repository.dart';
import '../../domain/usecases/auth_usecases.dart';

/// Sesión del usuario y estado de los formularios de acceso.
class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repository, this._preferences)
    : _signIn = SignIn(_repository),
      _signUp = SignUp(_repository),
      _resetPassword = ResetPassword(_repository) {
    _subscription = _repository.watchUser().listen(
      (user) {
        _user = user;
        _isReady = true;
        notifyListeners();
      },
      onError: (Object _) {
        _isReady = true;
        notifyListeners();
      },
    );
  }

  final AuthRepository _repository;
  final PreferencesRepository _preferences;
  final SignIn _signIn;
  final SignUp _signUp;
  final ResetPassword _resetPassword;
  late final StreamSubscription<AppUser?> _subscription;

  AppUser? _user;
  bool _isReady = false;
  bool _isBusy = false;
  String? _error;

  AppUser? get user => _user;

  /// `false` hasta conocer si existe una sesión guardada.
  bool get isReady => _isReady;
  bool get isBusy => _isBusy;
  String? get error => _error;
  String get lastEmail => _preferences.lastEmail;
  bool get onboardingDone => _preferences.onboardingDone;

  Future<void> completeOnboarding() async {
    await _preferences.completeOnboarding();
    notifyListeners();
  }

  Future<bool> signIn(String email, String password) => _run(() async {
    await _signIn(email: email, password: password);
    await _preferences.setLastEmail(email.trim());
  });

  Future<bool> signUp(String name, String email, String password) =>
      _run(() async {
        await _signUp(name: name, email: email, password: password);
        await _preferences.setLastEmail(email.trim());
      });

  Future<bool> resetPassword(String email) => _run(() => _resetPassword(email));

  Future<void> signOut() => _repository.signOut();

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  Future<bool> _run(Future<void> Function() action) async {
    if (_isBusy) return false;
    _isBusy = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on Failure catch (failure) {
      _error = failure.message;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
