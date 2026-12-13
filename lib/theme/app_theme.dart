import 'package:material_ui/material_ui.dart';

/// «ميعاد» identity — warm paper, deep aubergine ink, coral accent.
/// Deliberately different from the other lines: نيتروفون (neon green/navy),
/// الشرق (gold/charcoal), سُفرة (food warm), حضور (paper/copper),
/// سَير (graphite/amber) and شفا (medical blue).
class AppColors {
  static const paper = Color(0xFFFAF6EF);
  static const card = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1B1430);
  static const ink2 = Color(0xFF6B6183);
  static const ink3 = Color(0xFF9A91AD);
  static const line = Color(0xFFEAE2D6);
  static const primary = Color(0xFF40296F);
  static const primaryDark = Color(0xFF2C1B4F);
  static const primarySoft = Color(0xFFEDE6F9);
  static const accent = Color(0xFFF26A4B);
  static const accentSoft = Color(0xFFFDE8E2);
  static const mint = Color(0xFF1F8F76);
  static const mintSoft = Color(0xFFE1F3EE);
  static const star = Color(0xFFD9973F);
}

class AppTheme {
  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: Colors.white,
      primaryContainer: AppColors.primarySoft,
      onPrimaryContainer: AppColors.primaryDark,
      secondary: AppColors.accent,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.accentSoft,
      onSecondaryContainer: Color(0xFF7A2A18),
      tertiary: AppColors.mint,
      onTertiary: Colors.white,
      error: Color(0xFFC13515),
      onError: Colors.white,
      surface: AppColors.card,
      onSurface: AppColors.ink,
      surfaceContainerHighest: Color(0xFFF3ECE2),
      onSurfaceVariant: AppColors.ink2,
      outline: AppColors.line,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.paper,
      fontFamily: 'Plex',
      splashFactory: InkSparkle.splashFactory,
    );

    TextStyle display(double size, {FontWeight weight = FontWeight.w700}) =>
        TextStyle(
          fontFamily: 'Messiri',
          fontSize: size,
          fontWeight: weight,
          color: AppColors.ink,
          height: 1.25,
        );

    return base.copyWith(
      textTheme: base.textTheme
          .copyWith(
            displayLarge: display(34),
            displayMedium: display(28),
            displaySmall: display(24),
            headlineLarge: display(22),
            headlineMedium: display(20, weight: FontWeight.w600),
            headlineSmall: display(18, weight: FontWeight.w600),
            titleLarge: const TextStyle(
              fontFamily: 'Plex',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
            titleMedium: const TextStyle(
              fontFamily: 'Plex',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
            bodyLarge: const TextStyle(
              fontFamily: 'Plex',
              fontSize: 15,
              height: 1.55,
              color: AppColors.ink,
            ),
            bodyMedium: const TextStyle(
              fontFamily: 'Plex',
              fontSize: 13.5,
              height: 1.55,
              color: AppColors.ink2,
            ),
            bodySmall: const TextStyle(
              fontFamily: 'Plex',
              fontSize: 12,
              height: 1.5,
              color: AppColors.ink3,
            ),
            labelLarge: const TextStyle(
              fontFamily: 'Plex',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          )
          .apply(fontFamily: 'Plex'),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.ink,
        elevation: 0,
        centerTitle: false,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(54),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Plex',
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size.fromHeight(52),
          side: const BorderSide(color: AppColors.line, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Plex',
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: const TextStyle(
            fontFamily: 'Plex',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: const TextStyle(color: AppColors.ink3, fontFamily: 'Plex'),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.line,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(fontFamily: 'Plex', fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
