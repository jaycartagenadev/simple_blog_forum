import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';

/// Wraps Supabase auth state as a ChangeNotifier so both Provider-based
/// widgets and go_router's `refreshListenable` can react to sign in/out.
class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  late final StreamSubscription<AuthState> _authSub;

  bool _isLoading = false;
  String? _errorMessage;

  AuthProvider() {
    _authSub = _authService.onAuthStateChange.listen((data) {
      notifyListeners();
    });
  }

  User? get currentUser => _authService.currentUser;
  bool get isAuthenticated => _authService.isAuthenticated;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<bool> signUp({required String email, required String password}) {
    return _run(() => _authService.signUp(email: email, password: password));
  }

  Future<bool> signIn({required String email, required String password}) {
    return _run(() => _authService.signIn(email: email, password: password));
  }

  Future<void> signOut() async {
    await _authService.signOut();
    notifyListeners();
  }

  Future<bool> _run(Future<void> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      _isLoading = false;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _isLoading = false;
      _errorMessage = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Something went wrong. Please try again.';
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _authSub.cancel();
    super.dispose();
  }
}
