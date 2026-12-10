import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'firestore_service.dart';

/// Error with a message that is safe to show to the user.
class AuthException implements Exception {
  final String message;
  AuthException(this.message);

  @override
  String toString() => message;
}

/// Teacher login using Firebase Authentication (email + password)
/// through the REST API. One shared instance for the whole app.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const _signInUrl =
      'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword';

  String? _idToken;
  String? email;

  bool get isLoggedIn => _idToken != null;

  Future<void> signIn(String email, String password) async {
    try {
      final res = await http
          .post(
            Uri.parse('$_signInUrl?key=${FirestoreService.apiKey}'),
            headers: FirestoreService.headers,
            body: jsonEncode({
              'email': email,
              'password': password,
              'returnSecureToken': true,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(res.body);
      if (res.statusCode != 200) {
        final code = (data['error']?['message'] ?? '').toString();
        throw AuthException(_friendly(code));
      }
      _idToken = data['idToken'] as String?;
      this.email = data['email'] as String?;
    } on AuthException {
      rethrow;
    } on TimeoutException {
      throw AuthException('The request timed out. Check your connection.');
    } catch (_) {
      throw AuthException(
          'Could not reach the server. Check your internet connection.');
    }
  }

  void signOut() {
    _idToken = null;
    email = null;
  }

  String _friendly(String code) {
    if (code.contains('INVALID_LOGIN_CREDENTIALS') ||
        code.contains('INVALID_PASSWORD') ||
        code.contains('EMAIL_NOT_FOUND')) {
      return 'Wrong email or password.';
    }
    if (code.contains('INVALID_EMAIL')) return 'Enter a valid email address.';
    if (code.contains('USER_DISABLED')) return 'This account has been disabled.';
    if (code.contains('TOO_MANY_ATTEMPTS')) {
      return 'Too many attempts. Wait a few minutes and try again.';
    }
    if (code.contains('OPERATION_NOT_ALLOWED') ||
        code.contains('CONFIGURATION_NOT_FOUND')) {
      return 'Email/password sign-in is not enabled in Firebase yet.';
    }
    if (code.contains('API key')) {
      return 'Invalid API key. Check the key you ran the app with.';
    }
    return 'Login failed${code.isEmpty ? '' : ' ($code)'}.';
  }
}