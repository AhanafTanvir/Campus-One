import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/presentation/settings_controller.dart';
import 'biometric_service.dart';

/// The time source, replaced in tests.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// True while the app is hidden behind the biometric lock.
///
/// This only covers the screen. Whether the student is signed in is up to the
/// portal.
final appLockProvider = NotifierProvider<AppLock, bool>(AppLock.new);

class AppLock extends Notifier<bool> {
  /// Time in the background after which the app locks again.
  static const lockAfter = Duration(minutes: 1);

  DateTime? _hiddenAt;

  @override
  bool build() => ref.read(settingsProvider).biometricLock;

  Future<bool> unlock() async {
    if (!state) return true;
    final ok = await ref
        .read(biometricServiceProvider)
        .authenticate('Unlock AIUB One');
    if (ok) state = false;
    return ok;
  }

  /// Leaves the lock after signing out, when nothing is left to protect.
  Future<void> remove() async {
    await ref.read(settingsProvider.notifier).setBiometricLock(false);
    state = false;
  }

  void onHidden() => _hiddenAt ??= ref.read(clockProvider)();

  void onResumed() {
    final hiddenAt = _hiddenAt;
    _hiddenAt = null;
    if (hiddenAt == null || !ref.read(settingsProvider).biometricLock) return;
    if (ref.read(clockProvider)().difference(hiddenAt) >= lockAfter) {
      state = true;
    }
  }
}
