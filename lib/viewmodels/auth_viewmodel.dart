import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'package:nature_verse/services/auth_service.dart';

/// ViewModel for LoginScreen authentication state and error mapping.
class LoginViewModel extends ChangeNotifier {
  final AuthService _authService;

  LoginViewModel({AuthService? authService})
      : _authService = authService ?? AuthService();

  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  bool _isLoading = false;

  bool get hidePassword => _hidePassword;
  bool get hideConfirmPassword => _hideConfirmPassword;
  bool get isLoading => _isLoading;

  void togglePasswordVisibility() {
    _hidePassword = !_hidePassword;
    notifyListeners();
  }

  void toggleConfirmPasswordVisibility() {
    _hideConfirmPassword = !_hideConfirmPassword;
    notifyListeners();
  }

  /// Returns `null` on success, or a user-friendly error message on failure.
  Future<String?> login({
    required String emailOrUsername,
    required String password,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      await _authService.login(
        emailOrUsername: emailOrUsername.trim(),
        password: password,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
          return e.message ?? 'No account found. Check your email or username.';
        case 'wrong-password':
          return 'Incorrect password. Please try again.';
        case 'invalid-credential':
          return 'Invalid email/username or password.';
        case 'invalid-email':
          return 'Please enter a valid email.';
        case 'too-many-requests':
          return 'Too many attempts. Please try again later.';
        case 'permission-denied':
          return 'Firestore permission denied. Check database rules.';
        default:
          return e.message ?? 'Login failed. Please try again.';
      }
    } catch (e) {
      debugPrint('LOGIN ERROR: $e');
      return 'Something went wrong. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}

/// ViewModel for SignupScreen registration state and error mapping.
class SignupViewModel extends ChangeNotifier {
  final AuthService _authService;

  SignupViewModel({AuthService? authService})
      : _authService = authService ?? AuthService();

  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  bool _isLoading = false;

  bool get hidePassword => _hidePassword;
  bool get hideConfirmPassword => _hideConfirmPassword;
  bool get isLoading => _isLoading;

  void togglePasswordVisibility() {
    _hidePassword = !_hidePassword;
    notifyListeners();
  }

  void toggleConfirmPasswordVisibility() {
    _hideConfirmPassword = !_hideConfirmPassword;
    notifyListeners();
  }

  /// Returns `null` on success, or a user-friendly error message on failure.
  Future<String?> signup({
    required String name,
    required String username,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      await _authService.signup(
        name: name.trim(),
        username: username.trim(),
        email: email.trim(),
        password: password,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'email-already-in-use':
          return 'This email is already registered.';
        case 'weak-password':
          return 'Please use a stronger password.';
        case 'username-already-in-use':
          return 'This username is already taken.';
        case 'invalid-email':
          return 'Please enter a valid email.';
        case 'permission-denied':
          return 'Database permission denied. Check Firestore rules.';
        default:
          return e.message ?? 'Signup failed. Please try again.';
      }
    } catch (_) {
      return 'Something went wrong. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}

/// ViewModel for ForgotPasswordScreen reset state and error mapping.
class ForgotPasswordViewModel extends ChangeNotifier {
  final AuthService _authService;

  ForgotPasswordViewModel({AuthService? authService})
      : _authService = authService ?? AuthService();

  bool _isLoading = false;

  bool get isLoading => _isLoading;

  /// Returns `null` on success, or a user-friendly error message on failure.
  Future<String?> resetPassword(String email) async {
    _isLoading = true;
    notifyListeners();

    try {
      await _authService.resetPassword(email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'user-not-found':
          return 'No account found with this email.';
        case 'too-many-requests':
          return 'Too many requests. Please try again later.';
        default:
          return e.message ?? 'Unable to send reset email.';
      }
    } catch (_) {
      return 'Something went wrong. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
