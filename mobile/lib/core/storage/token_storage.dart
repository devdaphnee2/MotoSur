import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Garde le jeton de connexion (Sanctum) dans le coffre sécurisé du téléphone.
///
/// Le jeton est comme un badge d'accès : celui qui le possède peut
/// parler à l'API en se faisant passer pour l'utilisateur. On ne le met
/// donc jamais dans un fichier ordinaire ni dans les journaux (logs).
class TokenStorage {
  // Le "coffre" fourni par flutter_secure_storage.
  // Sur Android, il chiffre les données avant de les enregistrer.
  final FlutterSecureStorage _storage;

  // Le nom sous lequel le jeton est rangé dans le coffre.
  static const String _tokenKey = 'auth_token';

  // On peut passer un coffre en paramètre (utile pour les tests),
  // sinon on en crée un par défaut.
  TokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  /// Enregistre le jeton (appelé juste après une connexion réussie).
  Future<void> saveToken(String token) {
    return _storage.write(key: _tokenKey, value: token);
  }

  /// Lit le jeton. Renvoie null s'il n'y en a pas (utilisateur déconnecté).
  Future<String?> readToken() {
    return _storage.read(key: _tokenKey);
  }

  /// Supprime le jeton (appelé à la déconnexion ou quand l'API répond 401).
  Future<void> clearToken() {
    return _storage.delete(key: _tokenKey);
  }

  /// Raccourci : vrai si un jeton est enregistré.
  Future<bool> hasToken() async {
    final token = await readToken();
    return token != null && token.isNotEmpty;
  }
}