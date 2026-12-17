import 'package:dio/dio.dart';

/// Les grandes familles d'erreurs possibles.
/// Les écrans pourront s'en servir pour réagir différemment
/// (ex. : renvoyer vers la connexion si c'est "unauthorized").
enum ApiErrorType {
  network,      // pas de connexion ou serveur injoignable
  timeout,      // le serveur met trop de temps à répondre
  unauthorized, // 401 : non connecté ou jeton expiré
  forbidden,    // 403 : connecté mais pas le droit
  notFound,     // 404 : ressource introuvable
  validation,   // 422 : données envoyées invalides
  server,       // 5xx : problème côté serveur
  unknown,      // tout le reste
}

/// Erreur unique renvoyée par ApiClient, quelle que soit la cause.
class ApiException implements Exception {
  /// Texte lisible, prêt à afficher à l'utilisateur.
  final String message;

  /// Code HTTP (404, 422...). Vaut null s'il n'y a pas eu de réponse.
  final int? statusCode;

  /// Erreurs de validation par champ, telles que Laravel les renvoie.
  /// Exemple : { "phone": ["Le numéro est déjà utilisé."] }
  final Map<String, dynamic>? errors;

  /// La famille d'erreur (voir l'énumération ci-dessus).
  final ApiErrorType type;

  const ApiException({
    required this.message,
    this.statusCode,
    this.errors,
    this.type = ApiErrorType.unknown,
  });

  /// Transforme une erreur technique de Dio en ApiException claire.
  factory ApiException.fromDio(DioException e) {
    // 1) Le serveur n'a pas répondu à temps.
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return const ApiException(
        message: 'Le serveur met trop de temps à répondre. Réessayez.',
        type: ApiErrorType.timeout,
      );
    }

       // 2) AUCUNE réponse du serveur : API arrêtée, mauvaise adresse, pas de
    //    réseau... (e.response == null veut dire "rien n'est revenu").
    if (e.response == null) {
      return const ApiException(
        message: 'Impossible de joindre le serveur. '
            'Vérifiez votre connexion et réessayez.',
        type: ApiErrorType.network,
      );
    }

    // 3) Le serveur a répondu, mais avec une erreur (404, 422, 500...).
    final status = e.response?.statusCode;
    final data = e.response?.data;

    // Notre API répond toujours avec { success, message, data, errors }.
    // On récupère donc le message et les erreurs envoyés par Laravel.
    String? serverMessage;
    Map<String, dynamic>? serverErrors;
    if (data is Map) {
      if (data['message'] is String) {
        serverMessage = data['message'] as String;
      }
      if (data['errors'] is Map) {
        serverErrors = Map<String, dynamic>.from(data['errors'] as Map);
      }
    }

    // On choisit la famille d'erreur et un message par défaut
    // utilisé si Laravel n'en a pas fourni.
    final ApiErrorType type;
    final String fallback;
    if (status == 401) {
      type = ApiErrorType.unauthorized;
      fallback = 'Session expirée. Veuillez vous reconnecter.';
    } else if (status == 403) {
      type = ApiErrorType.forbidden;
      fallback = "Vous n'avez pas l'autorisation d'effectuer cette action.";
    } else if (status == 404) {
      type = ApiErrorType.notFound;
      fallback = 'Ressource introuvable.';
    } else if (status == 422) {
      type = ApiErrorType.validation;
      fallback = 'Certaines informations sont invalides.';
    } else if (status != null && status >= 500) {
      type = ApiErrorType.server;
      fallback = 'Erreur du serveur. Réessayez dans un instant.';
    } else {
      type = ApiErrorType.unknown;
      fallback = 'Une erreur inattendue est survenue.';
    }

    return ApiException(
      message: serverMessage ?? fallback,
      statusCode: status,
      errors: serverErrors,
      type: type,
    );
  }

  /// Premier message de validation trouvé (pratique pour un formulaire).
  /// Exemple : renvoie "Le numéro est déjà utilisé." pour l'erreur ci-dessus.
  String? get firstValidationError {
    if (errors == null || errors!.isEmpty) return null;
    final first = errors!.values.first;
    if (first is List && first.isNotEmpty) return first.first.toString();
    return first.toString();
  }

  /// Ce qui s'affiche quand on écrit l'erreur dans un message ou un journal.
  @override
  String toString() => message;

    /// Code métier renvoyé par Laravel dans errors.code (ex. "OTP_EXPIRED").
  /// Permet à un écran de réagir précisément, sans dépendre du texte.
  /// Renvoie null si l'erreur n'en contient pas.
  String? get errorCode {
    final code = errors?['code'];
    return code is String ? code : null;
  }

    /// Premier message d'erreur de validation pour un champ précis.
  /// Exemple : fieldError('phone') renvoie "Ce numéro est déjà utilisé."
  /// Renvoie null si Laravel n'a rien signalé pour ce champ.
  String? fieldError(String field) {
    final value = errors?[field];
    if (value is List && value.isNotEmpty) return value.first.toString();
    if (value is String) return value;
    return null;
  }
}


/// Les codes métier envoyés par Laravel dans errors.code.
/// On les regroupe ici pour ne jamais écrire le texte à la main dans un écran.
class ApiErrorCode {
  ApiErrorCode._();

  static const String invalidCredentials = 'INVALID_CREDENTIALS'; // 401
  static const String phoneNotVerified = 'PHONE_NOT_VERIFIED'; // 403
  static const String accountSuspended = 'ACCOUNT_SUSPENDED'; // 403
  static const String otpExpired = 'OTP_EXPIRED'; // 422
  static const String otpInvalid = 'OTP_INVALID'; // 422
  static const String otpLocked = 'OTP_LOCKED'; // 429
}