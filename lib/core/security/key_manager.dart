import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// There is a database, but its password is gone. Nothing can open it then.
class MissingKeyException implements Exception {
  const MissingKeyException();
  @override
  String toString() => 'The password of the database is missing.';
}

/// Keeps the password of the database.
class KeyManager {
  static final KeyManager instance = KeyManager._();
  KeyManager._();

  static const _keyName = 'artha_db_encryption_key_v1';

  // The password is stored encrypted. The key for that is made in the Android
  // Keystore and can't be copied out of it.
  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
      keyCipherAlgorithm:
          KeyCipherAlgorithm.RSA_ECB_OAEPwithSHA_256andMGF1Padding,
      storageCipherAlgorithm: StorageCipherAlgorithm.AES_GCM_NoPadding,
    ),
  );

  Future<bool> hasKey() async => await _read() != null;

  /// Returns the password, or makes one for a new database.
  ///
  /// If the database exists already, a missing password is an error. A new one
  /// would not open the database, and it would replace the old one for good.
  Future<String> getOrCreateKey({required bool databaseExists}) async {
    final existing = await _read();
    if (existing != null) return existing;
    if (databaseExists) throw const MissingKeyException();

    final key = _generate();
    await _storage.write(key: _keyName, value: key);
    return key;
  }

  Future<String?> _read() async {
    final key = await _storage.read(key: _keyName);
    return key == null || key.isEmpty ? null : key;
  }

  // 32 characters from a generator that is made for secrets
  String _generate() {
    const chars =
        r'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#$%^&*';
    final rng = Random.secure();
    return List.generate(32, (_) => chars[rng.nextInt(chars.length)]).join();
  }
}
