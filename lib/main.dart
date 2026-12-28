import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/storage/preferences.dart';
import 'core/storage/secure_store.dart';
import 'features/portal/data/session_keeper.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicenses();
  final prefs = await SharedPreferences.getInstance();
  // The iOS Keychain outlives the app. Without this, installing it again
  // could open the session of whoever used it last.
  if (!(prefs.getBool(PrefKeys.hasRunBefore) ?? false)) {
    await SessionKeeper(const DeviceSecureStore()).clear();
    await prefs.setBool(PrefKeys.hasRunBefore, true);
  }
  runApp(
    ProviderScope(
      // Nothing here should retry out of sight.
      retry: (_, _) => null,
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const AiubOneApp(),
    ),
  );
}

void _registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'AIUB Portal+ pages',
    ], await rootBundle.loadString('assets/portal_plus/LICENSES.txt'));
    for (final (font, file) in const [
      ('Inter', 'Inter-OFL.txt'),
      ('Source Code Pro', 'SourceCodePro-OFL.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        font,
      ], await rootBundle.loadString('assets/fonts/$file'));
    }
  });
}
