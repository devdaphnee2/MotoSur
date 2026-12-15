import 'package:material_ui/material_ui.dart';

/// Les couleurs de la charte graphique MotoSûr.
///
/// Elles sont regroupées ici pour qu'aucun écran n'écrive de code couleur
/// à la main : on écrira AppColors.navy plutôt que Color(0xFF0B2545).
class AppColors {
  // Constructeur privé : cette classe ne sert que de "boîte à valeurs".
  AppColors._();

  // Le format 0xFF + code hexadécimal : "FF" = couleur totalement opaque.
  static const Color navy = Color(0xFF0B2545); // couleur principale
  static const Color yellow = Color(0xFFFFB400); // actions et mise en avant
  static const Color sosRed = Color(0xFFD62828); // RÉSERVÉ au SOS et aux erreurs
  static const Color success = Color(0xFF2E9E5B); // confirmations
  static const Color info = Color(0xFF3A86FF); // liens, itinéraire sur la carte
  static const Color background = Color(0xFFF4F6F8); // fond des écrans
  static const Color surface = Color(0xFFFFFFFF); // cartes et formulaires
  static const Color textPrimary = Color(0xFF1F2933); // texte courant
  static const Color textSecondary = Color(0xFF5B6470); // légendes, aides
  static const Color border = Color(0xFFC9D1DA); // bordures des champs
  static const Color orange = Color(0xFFF26A1B); // boutons principaux (maquette)
}

/// Le thème global de l'application, appliqué dans main.dart.
class AppTheme {
  AppTheme._();

  /// "get" : s'utilise comme une valeur, avec AppTheme.light (sans parenthèses).
  static ThemeData get light {
    // Le ColorScheme dit à Flutter quelle couleur joue quel rôle.
    // "on..." = la couleur du texte ou de l'icône posés SUR cette couleur.
    // Ex. : onSecondary = texte sur un fond jaune -> bleu nuit (lisible).
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.navy,
      onPrimary: Colors.white,
      secondary: AppColors.yellow,
      onSecondary: AppColors.navy,
      error: AppColors.sosRed,
      onError: Colors.white,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
    );

    // Bordure arrondie commune à tous les champs de saisie.
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.border),
    );

    return ThemeData(
      // Material 3 : la version moderne des composants Flutter.
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,

      // Barre du haut : fond bleu nuit, texte blanc.
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        elevation: 0,
      ),

      // Bouton principal (FilledButton) : jaune, texte bleu nuit,
      // hauteur 52 (facile à toucher d'une main), coins arrondis.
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

      // Bouton secondaire (OutlinedButton) : contour bleu nuit.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          minimumSize: const Size.fromHeight(52),
          side: const BorderSide(color: AppColors.navy, width: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),

      // Champs de saisie : fond blanc, bordure grise, bordure bleue au focus.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.info, width: 2),
        ),
      ),
    );
  }
}