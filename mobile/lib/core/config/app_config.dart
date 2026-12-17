/// Configuration générale de l'application MotoSûr.
///
/// On regroupe ici toutes les valeurs "réglables" au même endroit :
/// si l'adresse de l'API change, on ne modifie que ce fichier.
class AppConfig {
  // Constructeur privé : on n'a jamais besoin de créer un objet AppConfig,
  // on utilise seulement ses valeurs statiques (AppConfig.baseUrl).
  AppConfig._();

  /// Adresse du serveur Laravel.
  ///
  /// - 10.0.2.2 est l'adresse spéciale de l'ÉMULATEUR Android qui désigne
  ///   ton PC. (127.0.0.1 désignerait l'émulateur lui-même, pas ton PC.)
  /// - String.fromEnvironment permet de la changer SANS modifier le code,
  ///   par exemple pour un vrai téléphone :
  ///   flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8000
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  /// Toutes les routes de l'API Laravel commencent par /api
  static const String apiPrefix = '/api';

  /// Version affichée dans les paramètres (à garder égale à celle de pubspec.yaml).
  static const String appVersion = '1.0.0';

  /// Temps maximum pour établir la connexion avec le serveur.
  static const Duration connectTimeout = Duration(seconds: 10);

  /// Temps maximum pour recevoir la réponse une fois connecté.
  static const Duration receiveTimeout = Duration(seconds: 15);
}