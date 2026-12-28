import 'package:artha/core/security/key_manager.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Stands in for the Android side of flutter_secure_storage.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  final keys = KeyManager.instance;
  late Map<String, String> saved;
  late bool broken;

  setUp(() {
    saved = {};
    broken = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (broken) throw PlatformException(code: 'keystore');
      final key = call.arguments['key'] as String;
      if (call.method == 'write') saved[key] = call.arguments['value'];
      return call.method == 'read' ? saved[key] : null;
    });
  });

  test('a new database gets a new password of 32 characters', () async {
    expect(await keys.hasKey(), isFalse);
    final key = await keys.getOrCreateKey(databaseExists: false);
    expect(key, hasLength(32));
    expect(saved.values, [key]);
    expect(await keys.hasKey(), isTrue);
  });

  test('later the same password comes back', () async {
    final key = await keys.getOrCreateKey(databaseExists: false);
    expect(await keys.getOrCreateKey(databaseExists: true), key);
  });

  test('two phones do not get the same password', () async {
    final first = await keys.getOrCreateKey(databaseExists: false);
    saved.clear();
    expect(await keys.getOrCreateKey(databaseExists: false), isNot(first));
  });

  test('an existing database never gets a new password', () async {
    await expectLater(keys.getOrCreateKey(databaseExists: true),
        throwsA(isA<MissingKeyException>()));
    expect(saved, isEmpty);
  });

  test('a storage that fails for a moment does not lose the password',
      () async {
    final key = await keys.getOrCreateKey(databaseExists: false);
    broken = true;
    await expectLater(keys.getOrCreateKey(databaseExists: true),
        throwsA(isA<PlatformException>()));
    broken = false;
    expect(await keys.getOrCreateKey(databaseExists: true), key);
  });
}
