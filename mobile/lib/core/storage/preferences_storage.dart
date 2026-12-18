import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Les préférences de l'utilisateur gardées sur le téléphone (thème...).
class PreferencesStorage {
  final FlutterSecureStorage _storage;

  static const String _themeKey = 'pref_theme_mode';

  PreferencesStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  Future<String?> readThemeMode() => _storage.read(key: _themeKey);

  Future<void> saveThemeMode(String value) =>
      _storage.write(key: _themeKey, value: value);
}