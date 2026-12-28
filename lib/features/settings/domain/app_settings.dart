import 'package:material_ui/material_ui.dart' show ThemeMode, immutable;

import '../../portal/domain/portal_look.dart';

@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.portalLook = PortalLook.portalPlus,
    this.biometricLock = false,
    this.keepSession = true,
  });

  final ThemeMode themeMode;

  final PortalLook portalLook;
  final bool biometricLock;

  /// Only used on iOS, where the system would forget the session.
  final bool keepSession;

  AppSettings copyWith({
    ThemeMode? themeMode,
    PortalLook? portalLook,
    bool? biometricLock,
    bool? keepSession,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    portalLook: portalLook ?? this.portalLook,
    biometricLock: biometricLock ?? this.biometricLock,
    keepSession: keepSession ?? this.keepSession,
  );
}
