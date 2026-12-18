import 'package:material_ui/material_ui.dart';

/// Texte secondaire (sous-titres, aides). Sa couleur suit le thème actif :
/// gris foncé en thème clair, gris clair en thème sombre.
class MutedText extends StatelessWidget {
  final String text;
  final TextAlign? textAlign;
  final double? fontSize;

  const MutedText(this.text, {super.key, this.textAlign, this.fontSize});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: textAlign,
      style: TextStyle(
        fontSize: fontSize,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}