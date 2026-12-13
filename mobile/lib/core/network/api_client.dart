import 'package:dio/dio.dart';

import 'package:motosur/core/config/app_config.dart';
import 'package:motosur/core/network/api_exception.dart';
import 'package:motosur/core/storage/token_storage.dart';

/// Client HTTP unique de l'application : tous les appels à l'API Laravel
/// passent par lui.
///
/// Les autres fichiers l'utilisent ainsi :
///   final data = await apiClient.get('/health');
/// et reçoivent directement le contenu du champ "data" de la réponse,
/// ou une ApiException claire en cas de problème.
class ApiClient {
  // Dio est la bibliothèque qui envoie réellement les requêtes HTTP.
  final Dio _dio;

  // Pour retrouver le jeton de connexion.
  final TokenStorage _tokenStorage;

    ApiClient({required this._tokenStorage, Dio? dio}) : _dio = dio ?? Dio() {
    // Réglages communs à toutes les requêtes.
    _dio.options = BaseOptions(
      // Adresse de base : toutes les routes s'ajoutent derrière.
      // Ex. : http://10.0.2.2:8000/api  +  /health
      baseUrl: '${AppConfig.baseUrl}${AppConfig.apiPrefix}',
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      // On demande à Laravel de répondre en JSON, même en cas d'erreur.
      headers: {'Accept': 'application/json'},
    );

    // Un intercepteur est un "poste de contrôle" : il voit passer chaque
    // requête avant son envoi. Ici, il y ajoute le jeton s'il existe.
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenStorage.readToken();
          if (token != null && token.isNotEmpty) {
            // Format attendu par Laravel Sanctum : "Bearer <jeton>".
            options.headers['Authorization'] = 'Bearer $token';
          }
          // On laisse la requête continuer son chemin.
          handler.next(options);
        },
      ),
    );
  }

  // ------------------------------------------------------------------
  // Les 5 méthodes que les autres fichiers utiliseront.
  // "path" est la partie après /api, par exemple '/health' ou '/auth/login'.
  // ------------------------------------------------------------------

  Future<dynamic> get(String path, {Map<String, dynamic>? queryParameters}) {
    return _send(() => _dio.get(path, queryParameters: queryParameters));
  }

  Future<dynamic> post(String path, {Object? body}) {
    return _send(() => _dio.post(path, data: body));
  }

  Future<dynamic> put(String path, {Object? body}) {
    return _send(() => _dio.put(path, data: body));
  }

  Future<dynamic> patch(String path, {Object? body}) {
    return _send(() => _dio.patch(path, data: body));
  }

  Future<dynamic> delete(String path) {
    return _send(() => _dio.delete(path));
  }

  // ------------------------------------------------------------------
  // Mécanique interne
  // ------------------------------------------------------------------

  /// Exécute une requête et gère les erreurs au même endroit pour tous.
  Future<dynamic> _send(Future<Response<dynamic>> Function() request) async {
    try {
      final response = await request();
      return _unwrap(response);
    } on DioException catch (e) {
      // 401 = jeton refusé ou expiré : on l'efface pour ne pas le
      // renvoyer à chaque requête. L'écran saura qu'il faut se reconnecter
      // grâce au type ApiErrorType.unauthorized.
      if (e.response?.statusCode == 401) {
        await _tokenStorage.clearToken();
      }
      // On transforme l'erreur technique en erreur claire.
      throw ApiException.fromDio(e);
    }
  }

  /// Ouvre l'enveloppe { success, message, data, errors } de Laravel
  /// et renvoie uniquement le contenu de "data".
  dynamic _unwrap(Response<dynamic> response) {
    final body = response.data;

    // Réponse sans contenu (ex. 204) : rien à renvoyer.
    if (body == null || body == '') return null;

    if (body is Map) {
      // success=false avec un code 200 ne devrait pas arriver,
      // mais on se protège quand même.
      if (body['success'] == false) {
        throw ApiException(
          message: (body['message'] as String?) ?? 'Une erreur est survenue.',
          statusCode: response.statusCode,
        );
      }
      return body['data'];
    }

    // Réponse qui n'est pas du JSON de notre API : on la rend telle quelle.
    return body;
  }
}
