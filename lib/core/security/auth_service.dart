import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';

enum AuthResult { success, failed, cancelled, lockedOut, notAvailable }

/// Asks for the fingerprint, the face or the PIN of the phone.
class AuthService {
  static final AuthService instance = AuthService._();
  AuthService._();

  final _auth = LocalAuthentication();

  /// Whether the phone has a screen lock that can protect the app.
  Future<bool> isSupported() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return true; // not known: better ask than open
    }
  }

  Future<AuthResult> authenticate() async {
    try {
      final ok = await _auth.authenticate(
        localizedReason: 'Unlock Artha to see your finances',
        persistAcrossBackgrounding: true,
        authMessages: const [
          AndroidAuthMessages(signInTitle: 'Artha', cancelButton: 'Cancel'),
        ],
      );
      return ok ? AuthResult.success : AuthResult.failed;
    } on LocalAuthException catch (e) {
      return switch (e.code) {
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.systemCanceled ||
        LocalAuthExceptionCode.timeout =>
          AuthResult.cancelled,
        LocalAuthExceptionCode.temporaryLockout ||
        LocalAuthExceptionCode.biometricLockout =>
          AuthResult.lockedOut,
        LocalAuthExceptionCode.noCredentialsSet => AuthResult.notAvailable,
        _ => AuthResult.failed,
      };
    } on PlatformException {
      return AuthResult.failed;
    }
  }

  String label(AuthResult r) => switch (r) {
        AuthResult.success => 'Unlocked',
        AuthResult.failed => 'That did not work. Try again.',
        AuthResult.cancelled => 'Cancelled.',
        AuthResult.lockedOut =>
          'Too many attempts. Wait a little, or unlock the phone with its PIN.',
        AuthResult.notAvailable => 'This phone has no screen lock.',
      };
}
