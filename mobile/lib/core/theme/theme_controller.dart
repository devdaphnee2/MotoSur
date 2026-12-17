import 'package:material_ui/material_ui.dart';

import 'package:motosur/core/storage/preferences_storage.dart';

/// Garde en mémoire le thème choisi (clair, sombre ou celui du téléphone).
/// Quand il change, l'application entière se redessine.
class ThemeController extends ChangeNotifier {
  final PreferencesStorage _storage;

  // Par défaut : on suit le réglage du téléphone.
  ThemeMode _mode = ThemeMode.system;

  // "this._storage" range directement la valeur reçue dans le champ.
  // Pour celui qui appelle, le paramètre s'appelle toujours "storage".
  ThemeController({required this._storage});

  ThemeMode get mode => _mode;

  /// Lit le choix enregistré (appelé au démarrage de l'application).
  Future<void> load() async {
    try {
      final saved = await _storage.readThemeMode();
      _mode = ThemeMode.values.firstWhere(
        (m) => m.name == saved,
        orElse: () => ThemeMode.system,
      );
      notifyListeners();
    } catch (_) {
      // Lecture impossible : on garde le thème du téléphone.
    }
  }

  /// Change le thème tout de suite, puis l'enregistre.
  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    try {
      await _storage.saveThemeMode(mode.name);
    } catch (_) {
      // Pas grave : le choix vaut pour cette session.
    }
  }
}