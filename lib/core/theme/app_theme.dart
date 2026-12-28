import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_text.dart';
import 'app_tokens.dart';

abstract final class AppTheme {
  static final light = _build(Brightness.light, AppColors.light);
  static final dark = _build(Brightness.dark, AppColors.dark);

  static ThemeData _build(Brightness brightness, AppColors c) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: const Color(0xFF174A9C),
          brightness: brightness,
        ).copyWith(
          primary: c.primary,
          onPrimary: c.onPrimary,
          primaryContainer: c.primaryContainer,
          onPrimaryContainer: c.onPrimaryContainer,
          secondary: c.secondary,
          secondaryContainer: c.secondaryContainer,
          onSecondaryContainer: c.onSecondaryContainer,
          surface: c.surface,
          onSurface: c.onSurface,
          onSurfaceVariant: c.onSurfaceVariant,
          outline: c.outline,
          outlineVariant: c.outlineVariant,
          error: c.error,
          errorContainer: c.errorContainer,
          onErrorContainer: c.onErrorContainer,
        );
    return ThemeData(
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.background,
      fontFamily: 'Inter',
      extensions: [c],
      textTheme: TextTheme(
        headlineLarge: AppText.headlineLg.copyWith(color: c.onSurface),
        headlineMedium: AppText.headlineMd.copyWith(color: c.onSurface),
        titleMedium: AppText.titleMd.copyWith(color: c.onSurface),
        titleSmall: AppText.titleSm.copyWith(color: c.onSurface),
        bodyMedium: AppText.bodyMd.copyWith(color: c.onSurface),
        bodySmall: AppText.bodySm.copyWith(color: c.onSurfaceVariant),
        labelLarge: AppText.labelLg.copyWith(color: c.onSurface),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xxl)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.onSurface,
        contentTextStyle: AppText.bodyMd.copyWith(color: c.surface),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.base),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: AppText.headlineMd.copyWith(color: c.onSurface),
        contentTextStyle: AppText.bodyMd.copyWith(color: c.onSurfaceVariant),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.xl),
        ),
      ),
    );
  }
}
