import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/preferences.dart';
import '../../portal/domain/portal_look.dart';
import '../domain/app_settings.dart';

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

class SettingsController extends Notifier<AppSettings> {
  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  AppSettings build() => AppSettings(
    themeMode:
        ThemeMode.values.asNameMap()[_prefs.getString(PrefKeys.themeMode)] ??
        ThemeMode.system,
    portalLook:
        PortalLook.values.asNameMap()[_prefs.getString(PrefKeys.portalLook)] ??
        PortalLook.portalPlus,
    biometricLock: _prefs.getBool(PrefKeys.biometricLock) ?? false,
    keepSession: _prefs.getBool(PrefKeys.keepSession) ?? true,
  );

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _prefs.setString(PrefKeys.themeMode, mode.name);
  }

  Future<void> setPortalLook(PortalLook look) async {
    state = state.copyWith(portalLook: look);
    await _prefs.setString(PrefKeys.portalLook, look.name);
  }

  Future<void> setBiometricLock(bool on) async {
    state = state.copyWith(biometricLock: on);
    await _prefs.setBool(PrefKeys.biometricLock, on);
  }

  Future<void> setKeepSession(bool on) async {
    state = state.copyWith(keepSession: on);
    await _prefs.setBool(PrefKeys.keepSession, on);
  }
}
