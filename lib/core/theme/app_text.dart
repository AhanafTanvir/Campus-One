import 'package:flutter/painting.dart';

/// Type scale from the AIUB One design system. Colour is set where it is used.
abstract final class AppText {
  static const _inter = 'Inter';
  static const _tabular = [FontFeature.tabularFigures()];

  static const display = TextStyle(
    fontFamily: _inter,
    fontSize: 28,
    height: 34 / 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
    fontFeatures: _tabular,
  );
  static const headlineLg = TextStyle(
    fontFamily: _inter,
    fontSize: 24,
    height: 30 / 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
  );
  static const headlineMd = TextStyle(
    fontFamily: _inter,
    fontSize: 20,
    height: 26 / 20,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.25,
  );
  static const titleMd = TextStyle(
    fontFamily: _inter,
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.15,
    fontFeatures: _tabular,
  );
  static const titleSm = TextStyle(
    fontFamily: _inter,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    fontFeatures: _tabular,
  );
  static const bodyMd = TextStyle(
    fontFamily: _inter,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  );
  static const bodySm = TextStyle(
    fontFamily: _inter,
    fontSize: 12,
    height: 18 / 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    fontFeatures: _tabular,
  );
  static const labelLg = titleSm;
  static const labelMd = TextStyle(
    fontFamily: _inter,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
    fontFeatures: _tabular,
  );
  static const labelSm = TextStyle(
    fontFamily: _inter,
    fontSize: 12,
    height: 14 / 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.2,
    fontFeatures: _tabular,
  );

  /// Course codes, student IDs and room numbers.
  static const mono = TextStyle(
    fontFamily: 'SourceCodePro',
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );
}
