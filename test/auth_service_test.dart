import 'package:artha/core/security/auth_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth_platform_interface/local_auth_platform_interface.dart';

/// Plays the Android side of local_auth.
class FakePhone extends LocalAuthPlatform {
  Object answer = true; // true, false, or the exception that is thrown
  Object secured = true;
  AuthenticationOptions? options;

  T _give<T>(Object value) => value is T ? value as T : throw value;

  @override
  Future<bool> isDeviceSupported() async => _give(secured);

  @override
  Future<bool> authenticate({
    required String localizedReason,
    required Iterable<AuthMessages> authMessages,
    AuthenticationOptions options = const AuthenticationOptions(),
  }) async {
    this.options = options;
    return _give(answer);
  }
}

void main() {
  final auth = AuthService.instance;
  late FakePhone phone;
  setUp(() => LocalAuthPlatform.instance = phone = FakePhone());

  test('success and failure', () async {
    expect(await auth.authenticate(), AuthResult.success);
    phone.answer = false;
    expect(await auth.authenticate(), AuthResult.failed);
  });

  test('the PIN of the phone is allowed, not only the fingerprint', () async {
    await auth.authenticate();
    expect(phone.options!.biometricOnly, isFalse);
  });

  test('no way to end the prompt escapes as an exception', () async {
    for (final code in LocalAuthExceptionCode.values) {
      phone.answer = LocalAuthException(code: code);
      expect(await auth.authenticate(), isNot(AuthResult.success),
          reason: '$code');
    }
    phone.answer = PlatformException(code: 'other');
    expect(await auth.authenticate(), AuthResult.failed);
  });

  test('cancelling and too many attempts are told apart', () async {
    const cases = {
      LocalAuthExceptionCode.userCanceled: AuthResult.cancelled,
      LocalAuthExceptionCode.systemCanceled: AuthResult.cancelled,
      LocalAuthExceptionCode.temporaryLockout: AuthResult.lockedOut,
      LocalAuthExceptionCode.biometricLockout: AuthResult.lockedOut,
      LocalAuthExceptionCode.noCredentialsSet: AuthResult.notAvailable,
    };
    for (final MapEntry(key: code, value: result) in cases.entries) {
      phone.answer = LocalAuthException(code: code);
      expect(await auth.authenticate(), result, reason: '$code');
    }
  });

  test('a phone without a screen lock is noticed', () async {
    expect(await auth.isSupported(), isTrue);
    phone.secured = false;
    expect(await auth.isSupported(), isFalse);
  });

  test('if the phone gives no answer, the app stays locked', () async {
    phone.secured = PlatformException(code: 'broken');
    expect(await auth.isSupported(), isTrue);
  });
}
