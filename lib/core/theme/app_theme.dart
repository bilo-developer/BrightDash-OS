import 'dart:ui';
import 'package:flutter/material.dart';

/// BrightDash OS — Winux Hybrid Design System
///
/// Dynamic theming based on wallpaper extraction.
class AppThemeData extends ThemeExtension<AppThemeData> {
  // ─── Surface Scale ───
  final Color background;
  final Color surfaceDim;
  final Color surfaceLowest;
  final Color surfaceLow;
  final Color surface;
  final Color surfaceHigh;
  final Color surfaceHighest;
  final Color surfaceBright;

  // Legacy aliases
  Color get scaffoldBg => background;
  Color get surfaceDark => surfaceLow;
  Color get surfaceMedium => surface;
  Color get surfaceLight => surfaceHigh;
  Color get surfaceHover => surfaceHighest;

  // ─── Primary & Accent ───
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;

  final Color secondary;
  final Color onSecondary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;

  final Color tertiary;
  final Color onTertiary;
  final Color tertiaryContainer;
  final Color onTertiaryContainer;

  // Accents
  Color get accentBlue => primaryContainer;
  final Color accentCyan;
  final Color accentPurple;
  final Color accentPink;
  final Color accentGreen;
  final Color accentOrange;
  final Color accentRed;

  // ─── Text Colors ───
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color outline;
  final Color outlineVariant;
  final Color surfaceTint;

  // Legacy text aliases
  Color get textPrimary => onSurface;
  Color get textSecondary => onSurfaceVariant;
  Color get textMuted => outline;

  // Error
  final Color error;
  final Color onError;
  final Color errorContainer;

  // Borders
  Color get borderSubtle => outlineVariant;
  Color get borderAccent => outline;

  // ─── Border Radius ───
  final double radiusSm = 4.0;
  final double radiusMd = 8.0;
  final double radiusLg = 12.0;
  final double radiusXl = 16.0;
  final double radiusXxl = 24.0;

  // ─── Spacing ───
  final double unit = 4.0;
  final double gutter = 16.0;
  final double marginMobile = 16.0;
  final double marginDesktop = 24.0;
  final double taskbarHeight = 56.0;
  final double windowPadding = 24.0;

  const AppThemeData({
    required this.background,
    required this.surfaceDim,
    required this.surfaceLowest,
    required this.surfaceLow,
    required this.surface,
    required this.surfaceHigh,
    required this.surfaceHighest,
    required this.surfaceBright,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryContainer,
    this.onSecondaryContainer = Colors.white,
    required this.tertiary,
    required this.onTertiary,
    required this.tertiaryContainer,
    this.onTertiaryContainer = Colors.white,
    required this.accentCyan,
    required this.accentPurple,
    required this.accentPink,
    required this.accentGreen,
    required this.accentOrange,
    required this.accentRed,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
    required this.surfaceTint,
    required this.error,
    required this.onError,
    required this.errorContainer,
  });

  @override
  AppThemeData copyWith({Color? primaryContainer}) {
    // A full copyWith is optional for our usecase right now.
    return this;
  }

  @override
  AppThemeData lerp(ThemeExtension<AppThemeData>? other, double t) {
    if (other is! AppThemeData) return this;
    return AppThemeData(
      background: Color.lerp(background, other.background, t)!,
      surfaceDim: Color.lerp(surfaceDim, other.surfaceDim, t)!,
      surfaceLowest: Color.lerp(surfaceLowest, other.surfaceLowest, t)!,
      surfaceLow: Color.lerp(surfaceLow, other.surfaceLow, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceHigh: Color.lerp(surfaceHigh, other.surfaceHigh, t)!,
      surfaceHighest: Color.lerp(surfaceHighest, other.surfaceHighest, t)!,
      surfaceBright: Color.lerp(surfaceBright, other.surfaceBright, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primaryContainer:
          Color.lerp(primaryContainer, other.primaryContainer, t)!,
      onPrimaryContainer:
          Color.lerp(onPrimaryContainer, other.onPrimaryContainer, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      onSecondary: Color.lerp(onSecondary, other.onSecondary, t)!,
      secondaryContainer:
          Color.lerp(secondaryContainer, other.secondaryContainer, t)!,
      tertiary: Color.lerp(tertiary, other.tertiary, t)!,
      onTertiary: Color.lerp(onTertiary, other.onTertiary, t)!,
      tertiaryContainer:
          Color.lerp(tertiaryContainer, other.tertiaryContainer, t)!,
      accentCyan: Color.lerp(accentCyan, other.accentCyan, t)!,
      accentPurple: Color.lerp(accentPurple, other.accentPurple, t)!,
      accentPink: Color.lerp(accentPink, other.accentPink, t)!,
      accentGreen: Color.lerp(accentGreen, other.accentGreen, t)!,
      accentOrange: Color.lerp(accentOrange, other.accentOrange, t)!,
      accentRed: Color.lerp(accentRed, other.accentRed, t)!,
      onSurface: Color.lerp(onSurface, other.onSurface, t)!,
      onSurfaceVariant:
          Color.lerp(onSurfaceVariant, other.onSurfaceVariant, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      outlineVariant: Color.lerp(outlineVariant, other.outlineVariant, t)!,
      surfaceTint: Color.lerp(surfaceTint, other.surfaceTint, t)!,
      error: Color.lerp(error, other.error, t)!,
      onError: Color.lerp(onError, other.onError, t)!,
      errorContainer: Color.lerp(errorContainer, other.errorContainer, t)!,
    );
  }
}

class AppTheme {
  AppTheme._();

  // ─── Border Radius ───
  static const double radiusSm = 4.0;
  static const double radiusMd = 8.0;
  static const double radiusLg = 12.0;
  static const double radiusXl = 16.0;
  static const double radiusXxl = 24.0;

  // ─── Spacing ───
  static const double unit = 4.0;
  static const double gutter = 16.0;
  static const double marginMobile = 16.0;
  static const double marginDesktop = 24.0;
  static const double taskbarHeight = 56.0;
  static const double windowPadding = 24.0;

  /// Mica effect
  static BoxDecoration micaDecoration(
    BuildContext context, {
    double opacity = 0.6,
    double borderRadius = 0,
    bool isCircular = false,
    Color? color,
  }) {
    final theme = context.theme;
    return BoxDecoration(
      color: (color ?? theme.surface).withOpacity(opacity),
      borderRadius: isCircular ? null : BorderRadius.circular(borderRadius),
      shape: isCircular ? BoxShape.circle : BoxShape.rectangle,
      border: Border.all(color: Colors.white.withOpacity(0.1), width: 1),
    );
  }

  /// Glass edge decoration
  static BoxDecoration glassDecoration(
    BuildContext context, {
    double opacity = 0.8,
    double borderRadius = 16,
    Color? color,
  }) {
    final theme = context.theme;
    return BoxDecoration(
      color: (color ?? theme.surface).withOpacity(opacity),
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: Colors.white.withOpacity(0.1), width: 1),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withOpacity(0.05),
          Colors.white.withOpacity(0.0),
        ],
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.3),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  /// Frosted glass
  static Widget frostedGlass(
    BuildContext context, {
    required Widget child,
    double blur = 30.0,
    double saturation = 1.5,
    double opacity = 0.6,
    double borderRadius = 16,
    Color? color,
  }) {
    final theme = context.theme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          decoration: BoxDecoration(
            color: (color ?? theme.surface).withOpacity(opacity),
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: Colors.white.withOpacity(0.1),
              width: 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }

  static ThemeData createTheme({
    required bool isDark,
    required Color primaryColor,
  }) {
    // Generate a tonal palette from the primary color.
    // For simplicity, we create slightly altered shades manually or use defaults if not using Material3 deep generator.
    final hsl = HSLColor.fromColor(primaryColor);
    final primaryLight =
        hsl.withLightness((hsl.lightness + 0.2).clamp(0.0, 1.0)).toColor();
    final primaryDark =
        hsl.withLightness((hsl.lightness - 0.2).clamp(0.0, 1.0)).toColor();

    final AppThemeData customTheme =
        isDark
            ? AppThemeData(
              background: const Color(0xFF131313),
              surfaceDim: const Color(0xFF131313),
              surfaceLowest: const Color(0xFF0E0E0E),
              surfaceLow: const Color(0xFF1B1B1C),
              surface: const Color(0xFF202020),
              surfaceHigh: const Color(0xFF2A2A2A),
              surfaceHighest: const Color(0xFF353535),
              surfaceBright: const Color(0xFF393939),
              primary: primaryLight,
              onPrimary: const Color(0xFF00315C),
              primaryContainer: primaryColor,
              onPrimaryContainer: Colors.white,
              secondary: const Color(0xFFFFB59E),
              onSecondary: const Color(0xFF5E1700),
              secondaryContainer: const Color(0xFFC33900),
              tertiary: const Color(0xFFFFB689),
              onTertiary: const Color(0xFF512300),
              tertiaryContainer: const Color(0xFFBC5B00),
              accentCyan: const Color(0xFF38C9D6),
              accentPurple: const Color(0xFF8B6CFF),
              accentPink: const Color(0xFFE06CFF),
              accentGreen: const Color(0xFF34D399),
              accentOrange: const Color(0xFFFB923C),
              accentRed: const Color(0xFFEF4444),
              onSurface: const Color(0xFFE5E2E1),
              onSurfaceVariant: const Color(0xFFC0C7D4),
              outline: const Color(0xFF8A919E),
              outlineVariant: const Color(0xFF404752),
              surfaceTint: primaryLight,
              error: const Color(0xFFFFB4AB),
              onError: const Color(0xFF690005),
              errorContainer: const Color(0xFF93000A),
            )
            : AppThemeData(
              background: const Color(0xFFF0F0F0),
              surfaceDim: const Color(0xFFE0E0E0),
              surfaceLowest: const Color(0xFFFFFFFF),
              surfaceLow: const Color(0xFFF8F8F8),
              surface: const Color(0xFFF2F2F2),
              surfaceHigh: const Color(0xFFEBEBEB),
              surfaceHighest: const Color(0xFFE6E6E6),
              surfaceBright: const Color(0xFFFFFFFF),
              primary: primaryColor,
              onPrimary: Colors.white,
              primaryContainer: primaryDark,
              onPrimaryContainer: Colors.white,
              secondary: const Color(0xFFC33900),
              onSecondary: Colors.white,
              secondaryContainer: const Color(0xFFFFB59E),
              onSecondaryContainer: const Color(0xFF5E1700),
              tertiary: const Color(0xFFBC5B00),
              onTertiary: Colors.white,
              tertiaryContainer: const Color(0xFFFFB689),
              onTertiaryContainer: const Color(0xFF512300),
              accentCyan: const Color(0xFF0093A3),
              accentPurple: const Color(0xFF5E39D3),
              accentPink: const Color(0xFFB022D3),
              accentGreen: const Color(0xFF059669),
              accentOrange: const Color(0xFFD97706),
              accentRed: const Color(0xFFDC2626),
              onSurface: const Color(0xFF1B1B1C),
              onSurfaceVariant: const Color(0xFF404752),
              outline: const Color(0xFF8A919E),
              outlineVariant: const Color(0xFFC0C7D4),
              surfaceTint: primaryColor,
              error: const Color(0xFFBA1A1A),
              onError: Colors.white,
              errorContainer: const Color(0xFFFFDAD6),
            );

    return ThemeData(
      brightness: isDark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: customTheme.background,
      fontFamily: 'Inter',
      extensions: [customTheme],
      colorScheme:
          isDark
              ? ColorScheme.dark(
                primary: customTheme.primaryContainer,
                secondary: customTheme.secondary,
                tertiary: customTheme.tertiary,
                surface: customTheme.surface,
                error: customTheme.error,
                onPrimary: customTheme.onPrimaryContainer,
                onSecondary: customTheme.onSecondary,
                onSurface: customTheme.onSurface,
                onError: customTheme.onError,
                outline: customTheme.outlineVariant,
              )
              : ColorScheme.light(
                primary: customTheme.primaryContainer,
                secondary: customTheme.secondary,
                tertiary: customTheme.tertiary,
                surface: customTheme.surface,
                error: customTheme.error,
                onPrimary: customTheme.onPrimaryContainer,
                onSecondary: customTheme.onSecondary,
                onSurface: customTheme.onSurface,
                onError: customTheme.onError,
                outline: customTheme.outlineVariant,
              ),
      iconTheme: IconThemeData(color: customTheme.onSurfaceVariant, size: 20),
      textTheme: TextTheme(
        displayLarge: TextStyle(
          fontSize: 48,
          fontWeight: FontWeight.w700,
          color: customTheme.onSurface,
          letterSpacing: -0.02 * 48,
          height: 56 / 48,
        ),
        displayMedium: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          color: customTheme.onSurface,
          height: 40 / 32,
        ),
        headlineMedium: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: customTheme.onSurface,
          height: 32 / 24,
        ),
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w500,
          color: customTheme.onSurface,
          height: 28 / 20,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: customTheme.onSurface,
          height: 24 / 16,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          color: customTheme.onSurface,
          height: 24 / 16,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: customTheme.onSurfaceVariant,
          height: 20 / 14,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: customTheme.outline,
          height: 16 / 12,
        ),
        labelLarge: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: customTheme.onSurface,
          letterSpacing: 0.02 * 13,
          height: 16 / 13,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: customTheme.outlineVariant,
        thickness: 1,
        space: 0,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.all(customTheme.outline),
        radius: const Radius.circular(6),
        thickness: WidgetStateProperty.all(4),
      ),
    );
  }
}

extension AppThemeExtension on BuildContext {
  AppThemeData get theme => Theme.of(this).extension<AppThemeData>()!;
}
