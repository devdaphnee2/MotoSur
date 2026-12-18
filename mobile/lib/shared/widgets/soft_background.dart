import 'package:material_ui/material_ui.dart';

/// Fond doux des pages de connexion et d'inscription : un grand cercle bleu
/// ciel très léger en haut à droite, qui s'estompe vers le bas.
class SoftBackground extends StatelessWidget {
  final Widget child;

  const SoftBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // La couleur du cercle : bleu ciel en thème clair, bleu profond en sombre.
    // Pour changer la teinte, c'est ICI.
    final skyBlue = isDark ? const Color(0xFF1B3A5C) : const Color(0xFFCDE8FF);

    // Le cercle est un peu plus large que l'écran, donc il déborde.
    final size = MediaQuery.sizeOf(context).width * 1.15;

    return ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: Stack(
        children: [
          Positioned(
            top: -size * 0.42,
            right: -size * 0.32,
            width: size,
            height: size,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                // Dégradé vertical : bleu ciel en haut, transparent en bas.
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [skyBlue, skyBlue.withAlpha(0)],
                ),
              ),
            ),
          ),
          // L'écran lui-même (formulaire) est posé par-dessus.
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}