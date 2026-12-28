import 'package:material_ui/material_ui.dart';

/// Colour roles from the AIUB One design system.
///
/// The light values come straight from the supplied design. The design has no
/// dark mode, so the dark values are derived from the same two brand hues.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.skyBlue,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.background,
    required this.surface,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.textSecondary,
    required this.surfaceContainer,
    required this.outline,
    required this.outlineVariant,
    required this.success,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.error,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.heroStart,
    required this.heroEnd,
    required this.shadow,
  });

  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color secondary;
  final Color skyBlue;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
  final Color background;
  final Color surface;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color textSecondary;
  final Color surfaceContainer;
  final Color outline;
  final Color outlineVariant;
  final Color success;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color warning;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color error;
  final Color errorContainer;
  final Color onErrorContainer;

  /// Hero card gradient. Text on it is always white, in both themes.
  final Color heroStart;
  final Color heroEnd;
  final Color shadow;

  static const light = AppColors(
    primary: Color(0xFF174A9C),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFD9E2FF),
    onPrimaryContainer: Color(0xFF002D6C),
    secondary: Color(0xFF00629E),
    skyBlue: Color(0xFF2196E8),
    secondaryContainer: Color(0xFFE8F1FF),
    onSecondaryContainer: Color(0xFF003355),
    background: Color(0xFFF5F8FD),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF172B4D),
    onSurfaceVariant: Color(0xFF4C5E83),
    textSecondary: Color(0xFF718096),
    surfaceContainer: Color(0xFFE8F1FF),
    outline: Color(0xFF98ABD4),
    outlineVariant: Color(0xFFD9E2FF),
    success: Color(0xFF128758),
    successContainer: Color(0xFFC0FFD7),
    onSuccessContainer: Color(0xFF005232),
    warning: Color(0xFF9E6D1C),
    warningContainer: Color(0xFFFFEEDC),
    onWarningContainer: Color(0xFF633F00),
    error: Color(0xFFD24251),
    errorContainer: Color(0xFFFFEDEC),
    onErrorContainer: Color(0xFF910425),
    heroStart: Color(0xFF174A9C),
    heroEnd: Color(0xFF00629E),
    shadow: Color(0x14174A9C),
  );

  static const dark = AppColors(
    primary: Color(0xFF9CC0FF),
    onPrimary: Color(0xFF06224F),
    primaryContainer: Color(0xFF25427A),
    onPrimaryContainer: Color(0xFFDCE6FF),
    secondary: Color(0xFF7CC4F8),
    skyBlue: Color(0xFF4AAEF2),
    secondaryContainer: Color(0xFF1C3157),
    onSecondaryContainer: Color(0xFFCFE3FF),
    background: Color(0xFF0B1424),
    surface: Color(0xFF14203A),
    onSurface: Color(0xFFE9EFFC),
    onSurfaceVariant: Color(0xFFAFBDDA),
    textSecondary: Color(0xFF93A3C2),
    surfaceContainer: Color(0xFF1B2A49),
    outline: Color(0xFF5B709C),
    outlineVariant: Color(0xFF2A3B60),
    success: Color(0xFF4CCB92),
    successContainer: Color(0xFF0E4630),
    onSuccessContainer: Color(0xFFB9F6D3),
    warning: Color(0xFFE3B05C),
    warningContainer: Color(0xFF4A3410),
    onWarningContainer: Color(0xFFFFE2B8),
    error: Color(0xFFD24251),
    errorContainer: Color(0xFF55202A),
    onErrorContainer: Color(0xFFFFD6D9),
    heroStart: Color(0xFF1B4C9E),
    heroEnd: Color(0xFF07517F),
    shadow: Color(0x33000000),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
