import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Loaded in `main` and overridden there. Holds nothing sensitive.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Override in main()'),
);

abstract final class PrefKeys {
  static const hasRunBefore = 'has_run_before';
  static const themeMode = 'theme_mode';
  static const biometricLock = 'biometric_lock';
  static const portalLook = 'portal_look';
  static const keepSession = 'keep_session';
}
