import 'package:material_ui/material_ui.dart';

/// Les couleurs de la charte graphique MotoSûr.
class AppColors {
  AppColors._();

  // --- Thème clair ---
  static const Color navy = Color(0xFF0B2545);
  static const Color yellow = Color(0xFFFFB400);
  static const Color orange = Color(0xFFF26A1B); // boutons principaux
  static const Color sosRed = Color(0xFFD62828); // SOS et erreurs
  static const Color success = Color(0xFF2E9E5B);
  static const Color info = Color(0xFF3A86FF);
  static const Color background = Color(0xFFF4F6F8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1F2933);
  static const Color textSecondary = Color(0xFF5B6470);
  static const Color border = Color(0xFFC9D1DA);

  // --- Thème sombre ---
  static const Color darkBackground = Color(0xFF0E1621);
  static const Color darkSurface = Color(0xFF16212E);
  static const Color darkBorder = Color(0xFF34445A);
  static const Color darkTextPrimary = Color(0xFFE6EAF0);
  static const Color darkTextSecondary = Color(0xFFA9B4C0);
}

/// Les deux thèmes de l'application.
class AppTheme {
  AppTheme._();

  static ThemeData get light => _build(
        scheme: const ColorScheme(
          brightness: Brightness.light,
          primary: AppColors.navy,
          onPrimary: Colors.white,
          secondary: AppColors.yellow,
          onSecondary: AppColors.navy,
          error: AppColors.sosRed,
          onError: Colors.white,
          surface: AppColors.surface,
          onSurface: AppColors.textPrimary,
          onSurfaceVariant: AppColors.textSecondary, // texte secondaire
          outline: AppColors.border,
          outlineVariant: Color(0xFFE3EAF0), // séparateurs
        ),
        background: AppColors.background,
        outlinedColor: AppColors.navy,
        outlinedSide: AppColors.navy,
      );

  static ThemeData get dark => _build(
        scheme: const ColorScheme(
          brightness: Brightness.dark,
          primary: Color(0xFF9CC3F5),
          onPrimary: AppColors.navy,
          secondary: AppColors.yellow,
          onSecondary: AppColors.navy,
          error: Color(0xFFFF6B6B),
          onError: Color(0xFF1F0A0A),
          surface: AppColors.darkSurface,
          onSurface: AppColors.darkTextPrimary,
          onSurfaceVariant: AppColors.darkTextSecondary,
          outline: AppColors.darkBorder,
          outlineVariant: Color(0xFF263447),
        ),
        background: AppColors.darkBackground,
        outlinedColor: AppColors.darkTextPrimary,
        outlinedSide: Color(0xFF6B7C93),
      );

  /// Construit un thème complet à partir de ses couleurs.
  /// Les deux thèmes ont exactement les mêmes formes et tailles : seules
  /// les couleurs changent.
  static ThemeData _build({
    required ColorScheme scheme,
    required Color background,
    required Color outlinedColor,
    required Color outlinedSide,
  }) {
    // Bordure arrondie commune à tous les champs de saisie.
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: scheme.outline),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,

      // Barre du haut : bleu nuit avec texte blanc, dans les deux thèmes.
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        elevation: 0,
      ),

      dividerTheme: DividerThemeData(color: scheme.outlineVariant),

      // Barre de navigation du bas.
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: const Color(0x33F26A1B), // orange clair
      ),

      // Bouton principal : orange, texte blanc, 52 de haut, coins arrondis.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.orange,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),

      // Bouton secondaire : contour.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: outlinedColor,
          minimumSize: const Size.fromHeight(52),
          side: BorderSide(color: outlinedSide, width: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),

      // Champs de saisie : fond de la surface, bordure bleue au focus.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.info, width: 2),
        ),
      ),
    );
  }
}