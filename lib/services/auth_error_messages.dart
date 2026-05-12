import 'package:firebase_auth/firebase_auth.dart';

/// Maps a `FirebaseAuthException.code` to a user-friendly message.
///
/// Covers JOM-109: wrong password, email in use, network errors and
/// the modern `invalid-credential` code returned by Firebase Auth when
/// email enumeration protection is enabled.
String authErrorMessage(Object error) {
  if (error is FirebaseAuthException) {
    switch (error.code) {
      // Login
      case 'user-not-found':
        return 'No account found for this email. Please register.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'invalid-credential':
        return 'Email or password is incorrect.';
      case 'invalid-email':
        return 'Invalid email format.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many failed attempts. Try again later.';

      // Register
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'operation-not-allowed':
        return 'Email/Password sign-in is not enabled in Firebase.';

      // Network
      case 'network-request-failed':
        return 'Network error. Check your internet connection.';
      case 'timeout':
        return 'Request timed out. Please try again.';

      default:
        return error.message ?? 'Authentication failed (${error.code}).';
    }
  }
  final msg = error.toString();
  if (msg.contains('SocketException') ||
      msg.contains('Failed host lookup') ||
      msg.contains('Network is unreachable')) {
    return 'Network error. Check your internet connection.';
  }
  return 'Unexpected error: $msg';
}
