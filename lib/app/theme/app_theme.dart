import 'package:flutter/material.dart';

abstract final class AppColors {
  static const Color primary = Color(0xFF493EE5);
  static const Color primaryContainer = Color(0xFF635BFF);
  static const Color primaryFixed = Color(0xFFE2DFFF);
  static const Color primaryFixedDim = Color(0xFFC3C0FF);

  static const Color secondary = Color(0xFF0058BE);
  static const Color secondaryContainer = Color(0xFF2170E4);
  static const Color tertiary = Color(0xFF6A37D3);
  static const Color tertiaryContainer = Color(0xFF8354EE);

  static const Color softBlue = Color(0xFFEEF2FF);
  static const Color softLavender = Color(0xFFF5F3FF);
  static const Color success = Color(0xFF16A34A);
  static const Color successSoft = Color(0xFFDCFCE7);

  static const Color backgroundLight = Color(0xFFFBF9F9);
  static const Color surfaceLowestLight = Color(0xFFFFFFFF);
  static const Color surfaceLowLight = Color(0xFFF5F3F3);
  static const Color surfaceContainerLight = Color(0xFFEFEDED);
  static const Color surfaceHighLight = Color(0xFFE9E8E7);
  static const Color inkPrimaryLight = Color(0xFF111111);
  static const Color inkSecondaryLight = Color(0xFF464555);
  static const Color outlineLight = Color(0xFF777587);
  static const Color outlineVariantLight = Color(0xFFC7C4D8);

  static const Color backgroundDark = Color(0xFF0F172A);
  static const Color surfaceLowestDark = Color(0xFF18181D);
  static const Color surfaceLowDark = Color(0xFF1E293B);
  static const Color surfaceContainerDark = Color(0xFF27272A);
  static const Color inkPrimaryDark = Color(0xFFF8FAFC);
  static const Color inkSecondaryDark = Color(0xFFCBD5E1);
  static const Color outlineVariantDark = Color(0xFF334155);

  static const Color error = Color(0xFFBA1A1A);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF93000A);
}

class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.card,
    required this.cardSubtle,
    required this.track,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.border,
    required this.softAccent,
    required this.softLavender,
  });

  final Color background;
  final Color card;
  final Color cardSubtle;
  final Color track;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color border;
  final Color softAccent;
  final Color softLavender;

  static const AppPalette light = AppPalette(
    background: AppColors.backgroundLight,
    card: AppColors.surfaceLowestLight,
    cardSubtle: AppColors.surfaceLowLight,
    track: AppColors.surfaceHighLight,
    inkPrimary: AppColors.inkPrimaryLight,
    inkSecondary: AppColors.inkSecondaryLight,
    border: AppColors.outlineVariantLight,
    softAccent: AppColors.softBlue,
    softLavender: AppColors.softLavender,
  );

  static const AppPalette dark = AppPalette(
    background: AppColors.backgroundDark,
    card: AppColors.surfaceLowestDark,
    cardSubtle: AppColors.surfaceLowDark,
    track: AppColors.surfaceContainerDark,
    inkPrimary: AppColors.inkPrimaryDark,
    inkSecondary: AppColors.inkSecondaryDark,
    border: AppColors.outlineVariantDark,
    softAccent: Color(0xFF1E1B4B),
    softLavender: Color(0xFF1E1B4B),
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? card,
    Color? cardSubtle,
    Color? track,
    Color? inkPrimary,
    Color? inkSecondary,
    Color? border,
    Color? softAccent,
    Color? softLavender,
  }) {
    return AppPalette(
      background: background ?? this.background,
      card: card ?? this.card,
      cardSubtle: cardSubtle ?? this.cardSubtle,
      track: track ?? this.track,
      inkPrimary: inkPrimary ?? this.inkPrimary,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      border: border ?? this.border,
      softAccent: softAccent ?? this.softAccent,
      softLavender: softLavender ?? this.softLavender,
    );
  }

  @override
  AppPalette lerp(covariant ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) {
      return this;
    }
    return AppPalette(
      background: Color.lerp(background, other.background, t)!,
      card: Color.lerp(card, other.card, t)!,
      cardSubtle: Color.lerp(cardSubtle, other.cardSubtle, t)!,
      track: Color.lerp(track, other.track, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
      softAccent: Color.lerp(softAccent, other.softAccent, t)!,
      softLavender: Color.lerp(softLavender, other.softLavender, t)!,
    );
  }
}

extension AppThemeX on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;

  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}

abstract final class AppTheme {
  static ThemeData get light => _buildTheme(Brightness.light, AppPalette.light);

  static ThemeData get dark => _buildTheme(Brightness.dark, AppPalette.dark);

  static ThemeData _buildTheme(Brightness brightness, AppPalette palette) {
    final isDark = brightness == Brightness.dark;
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: AppColors.primary,
        onPrimary: Colors.white,
        primaryContainer: AppColors.primaryContainer,
        onPrimaryContainer: Colors.white,
        secondary: AppColors.secondary,
        onSecondary: Colors.white,
        secondaryContainer: AppColors.secondaryContainer,
        tertiary: AppColors.tertiary,
        tertiaryContainer: AppColors.tertiaryContainer,
        error: AppColors.error,
        onError: Colors.white,
        errorContainer: AppColors.errorContainer,
        surface: palette.background,
        onSurface: palette.inkPrimary,
        onSurfaceVariant: palette.inkSecondary,
        outline: AppColors.outlineLight,
        outlineVariant: palette.border,
      ),
      scaffoldBackgroundColor: palette.background,
      extensions: <ThemeExtension<dynamic>>[palette],
    );

    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        displaySmall: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.56,
          color: palette.inkPrimary,
          height: 1.28,
        ),
        headlineMedium: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.36,
          color: palette.inkPrimary,
          height: 1.33,
        ),
        headlineSmall: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
          color: palette.inkPrimary,
          height: 1.35,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: palette.inkPrimary,
          height: 1.38,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          color: palette.inkSecondary,
          height: 1.5,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: palette.inkSecondary,
          height: 1.43,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: palette.inkSecondary,
          height: 1.5,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.card,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintStyle: TextStyle(
          color: isDark ? const Color(0xFF64748B) : AppColors.outlineLight,
          fontSize: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.border.withValues(alpha: 0.7)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.border.withValues(alpha: 0.7)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.primaryContainer,
            width: 1.6,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.error, width: 1.6),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryContainer,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.primaryFixedDim,
          disabledForegroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 50),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.inkPrimary,
          backgroundColor: palette.card,
          minimumSize: const Size(double.infinity, 48),
          side: BorderSide(color: palette.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
