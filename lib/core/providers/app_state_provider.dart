import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../security/auth_service.dart';
import '../security/key_manager.dart';
import 'transaction_provider.dart';

// Not "LockState": Flutter has a class with that name
enum AppLockState {
  checking, // figuring out which of the others it is
  locked, // show the lock screen
  unlocked, // show the app
  noAuth, // the phone has no screen lock, so the app can't have one
  noKey, // there is a database, but its password can't be read
}

final authServiceProvider = Provider((_) => AuthService.instance);
final keyManagerProvider = Provider((_) => KeyManager.instance);

/// Whether the phone has a screen lock
final phoneLockProvider =
    FutureProvider((ref) => ref.watch(authServiceProvider).isSupported());

class AppStateNotifier extends StateNotifier<AppLockState> {
  AppStateNotifier(this._ref) : super(AppLockState.checking) {
    check();
  }

  final Ref _ref;

  Future<void> check() async {
    state = AppLockState.checking;
    try {
      if (!await _ref.read(databaseProvider).exists()) {
        state = AppLockState.unlocked; // first start, nothing to protect yet
      } else if (await _ref.read(keyManagerProvider).hasKey()) {
        await lock();
      } else {
        state = AppLockState.noKey;
      }
    } catch (_) {
      state = AppLockState.noKey;
    }
  }

  void unlock() => state = AppLockState.unlocked;

  Future<void> lock() async {
    state = AppLockState.checking; // hides the content at once
    state = await _ref.read(authServiceProvider).isSupported()
        ? AppLockState.locked
        : AppLockState.noAuth;
  }
}

final appStateProvider =
    StateNotifierProvider<AppStateNotifier, AppLockState>(AppStateNotifier.new);
