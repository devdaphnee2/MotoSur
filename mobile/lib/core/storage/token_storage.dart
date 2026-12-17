import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Garde le jeton de connexion (Sanctum).
///
/// Deux emplacements :
/// - le COFFRE sécurisé du téléphone : le jeton survit à la fermeture de
///   l'application ("Se souvenir de moi" coché) ;
/// - la MÉMOIRE de l'application : le jeton disparaît dès qu'elle est fermée
///   ("Se souvenir de moi" décoché).
class TokenStorage {
  // Le "coffre" fourni par flutter_secure_storage.
  // Sur Android, il chiffre les données avant de les enregistrer.
  final FlutterSecureStorage _storage;

  // Le nom sous lequel le jeton est rangé dans le coffre.
  static const String _tokenKey = 'auth_token';

  // Copie du jeton gardée en mémoire pendant que l'application tourne.
  String? _memoryToken;

  TokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  /// Enregistre le jeton (appelé juste après une connexion réussie).
  ///
  /// [remember] vrai : on le range aussi dans le coffre, donc il sera encore
  /// là à la prochaine ouverture. Faux : on supprime toute copie du coffre,
  /// le jeton ne vit que dans la mémoire.
  Future<void> saveToken(String token, {bool remember = true}) async {
    _memoryToken = token;
    if (remember) {
      await _storage.write(key: _tokenKey, value: token);
    } else {
      await _storage.delete(key: _tokenKey);
    }
  }

  /// Lit le jeton : d'abord la mémoire, sinon le coffre.
  /// Renvoie null s'il n'y en a pas (utilisateur déconnecté).
  Future<String?> readToken() async {
    return _memoryToken ?? await _storage.read(key: _tokenKey);
  }

  /// Supprime le jeton PARTOUT (déconnexion, ou réponse 401 de l'API).
  Future<void> clearToken() async {
    _memoryToken = null;
    await _storage.delete(key: _tokenKey);
  }

  /// Raccourci : vrai si un jeton est disponible.
  Future<bool> hasToken() async {
    final token = await readToken();
    return token != null && token.isNotEmpty;
  }
}