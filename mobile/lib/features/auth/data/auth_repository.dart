

import 'package:motosur/core/network/api_client.dart';
import 'package:motosur/core/network/api_exception.dart';
import 'package:motosur/core/storage/token_storage.dart';
import 'package:motosur/features/auth/models/region_model.dart';
import 'package:motosur/features/auth/models/user_model.dart';

/// Ce que renvoie une inscription réussie.
class RegisterResult {
  /// Le compte créé (statut "pending" : le téléphone n'est pas encore vérifié).
  final UserModel user;

  /// Le code de vérification, renvoyé par Laravel UNIQUEMENT en développement
  /// (SMS simulé). En production, ce champ vaut null.
  final String? otpDebug;

  const RegisterResult({required this.user, this.otpDebug});
}

/// Tous les appels à l'API d'authentification.
class AuthRepository {
  final ApiClient _api;
  final TokenStorage _tokenStorage;

  AuthRepository({required this._api, required this._tokenStorage});

  /// GET /api/regions : la liste des régions pour le formulaire d'inscription.
  Future<List<RegionModel>> getRegions() async {
    final data = await _api.get('/regions');
    return (data as List)
        .map((e) => RegionModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// POST /api/auth/register : crée un compte CLIENT.
  /// Le rôle est fixé ici : l'application passager ne crée que des clients.
  Future<RegisterResult> register({
    required String firstName,
    required String lastName,
    required String phone,
    String? email,
    required String password,
    required String passwordConfirmation,
    required int regionId,
  }) async {
    final data = await _api.post(
      '/auth/register',
      body: {
        'first_name': firstName,
        'last_name': lastName,
        'phone': phone,
        // L'e-mail est facultatif : on ne l'envoie que s'il est rempli.
        if (email != null && email.isNotEmpty) 'email': email,
        'password': password,
        // Laravel exige le mot de passe répété sous ce nom exact.
        'password_confirmation': passwordConfirmation,
        'region_id': regionId,
        'role': 'client',
      },
    );

    final map = Map<String, dynamic>.from(data as Map);
    return RegisterResult(
      user: UserModel.fromJson(Map<String, dynamic>.from(map['user'] as Map)),
      otpDebug: map['otp_debug'] as String?,
    );
  }

  /// POST /api/auth/otp/send : renvoie un nouveau code par SMS.
  /// Renvoie le code de debug en développement, sinon null.
  Future<String?> sendOtp(String phone) async {
    final data = await _api.post('/auth/otp/send', body: {'phone': phone});
    return (data as Map)['otp_debug'] as String?;
  }

  /// POST /api/auth/otp/verify : vérifie le code reçu par SMS.
  /// Si le code est bon, Laravel renvoie un jeton : l'utilisateur est
  /// directement connecté, sans repasser par l'écran de connexion.
  Future<UserModel> verifyOtp({
    required String phone,
    required String code,
  }) async {
    final data = await _api.post(
      '/auth/otp/verify',
      body: {'phone': phone, 'code': code},
    );
    return _saveSession(data);
  }

    /// POST /api/auth/login : connexion par téléphone (ou e-mail).
  /// [remember] : garder la session après la fermeture de l'application.
  Future<UserModel> login({
    required String login,
    required String password,
    bool remember = true,
  }) async {
    final data = await _api.post(
      '/auth/login',
      body: {'login': login, 'password': password, 'device_name': 'mobile'},
    );
    return _saveSession(data, remember: remember);
  }

  /// Au démarrage de l'application : si un jeton est conservé, on demande
  /// le profil pour savoir si la session est encore valide.
  ///
  /// Renvoie l'utilisateur si oui, null s'il faut se reconnecter.
  /// Les autres erreurs (réseau coupé...) sont renvoyées telles quelles.
  Future<UserModel?> restoreSession() async {
    if (!await _tokenStorage.hasToken()) return null;
    try {
      return await getMe();
    } on ApiException catch (e) {
      // 401 : le jeton n'est plus valable (ApiClient l'a déjà effacé).
      if (e.type == ApiErrorType.unauthorized) return null;
      rethrow;
    }
  }

  /// GET /api/me : le profil à jour.
  Future<UserModel> getMe() async {
    final data = await _api.get('/me');
    return UserModel.fromJson(Map<String, dynamic>.from(data as Map));
  }

  /// PUT /api/me : modifie le profil.
  /// Seuls les champs fournis sont envoyés (le téléphone n'est pas modifiable).
  Future<UserModel> updateProfile({
    String? firstName,
    String? lastName,
    String? email,
    int? regionId,
  }) async {
    final data = await _api.put(
      '/me',
            body: {
        // Le "?" devant la valeur : la clé n'est ajoutée que si la valeur
        // n'est pas null. C'est la forme courte du "if (... != null)".
        'first_name': ?firstName,
        'last_name': ?lastName,
        'email': ?email,
        'region_id': ?regionId,
      },
    );
    return UserModel.fromJson(Map<String, dynamic>.from(data as Map));
  }

  /// POST /api/auth/logout puis suppression du jeton du téléphone.
  /// Même si le réseau est coupé, l'utilisateur doit pouvoir se déconnecter :
  /// on efface donc le jeton quoi qu'il arrive (bloc finally).
  Future<void> logout() async {
    try {
      await _api.post('/auth/logout');
    } on ApiException {
      // Rien à faire : on se déconnecte localement de toute façon.
    } finally {
      await _tokenStorage.clearToken();
    }
  }
  /// Range le jeton reçu (dans le coffre ou seulement en mémoire selon
  /// [remember]) et renvoie l'utilisateur.
  Future<UserModel> _saveSession(dynamic data, {bool remember = true}) async {
    final map = Map<String, dynamic>.from(data as Map);
    await _tokenStorage.saveToken(map['token'] as String, remember: remember);
    return UserModel.fromJson(Map<String, dynamic>.from(map['user'] as Map));
  }
}