import 'package:flutter/foundation.dart';

import 'package:motosur/core/network/api_exception.dart';
import 'package:motosur/features/auth/data/auth_repository.dart';
import 'package:motosur/features/auth/models/user_model.dart';

/// Les trois états possibles de la session.
enum AuthStatus {
  unknown, // au démarrage : on vérifie si un jeton valide est conservé
  authenticated, // un utilisateur est connecté
  unauthenticated, // personne n'est connecté
}

/// Garde en mémoire "qui est connecté" et expose les actions
/// (inscription, connexion, déconnexion...).
///
/// ChangeNotifier : quand on appelle notifyListeners(), tous les écrans et
/// le routeur qui écoutent cet objet sont prévenus et se mettent à jour.
///
/// Règle de conception : les méthodes qui appellent l'API laissent remonter
/// l'ApiException. C'est l'ÉCRAN qui l'attrape pour afficher le message.
/// Le provider, lui, ne gère que l'état de la session.
class AuthProvider extends ChangeNotifier {
  final AuthRepository _repository;

  AuthProvider({required this._repository});

  // --- L'état (privé : seules les méthodes ci-dessous le modifient) ---
  AuthStatus _status = AuthStatus.unknown;
  UserModel? _user;
  String? _pendingPhone;
  String? _debugOtp;

  // --- Lecture de l'état (publique : les écrans peuvent seulement lire) ---
  AuthStatus get status => _status;
  UserModel? get user => _user;
  bool get isAuthenticated => _status == AuthStatus.authenticated;

  /// Le numéro dont le téléphone doit être vérifié (écran du code OTP).
  String? get pendingPhone => _pendingPhone;

  /// Le code simulé renvoyé par Laravel en développement.
  /// kDebugMode : vrai seulement dans une version de développement,
  /// donc ce code ne s'affichera jamais dans l'application finale.
  String? get debugOtp => kDebugMode ? _debugOtp : null;

  // ------------------------------------------------------------------
  // Démarrage
  // ------------------------------------------------------------------

  /// Appelé une fois au lancement : si un jeton est conservé dans le coffre,
  /// on vérifie auprès de l'API qu'il est encore valide.
  Future<void> restoreSession() async {
    try {
      _setSession(await _repository.restoreSession());
    } on ApiException {
      // Impossible de vérifier (réseau coupé, serveur arrêté...) :
      // on affiche la connexion. Le jeton reste dans le coffre ; seul un
      // refus 401 du serveur l'efface. (Amélioration prévue en T38.)
      _setSession(null);
    }
  }

  // ------------------------------------------------------------------
  // Inscription et vérification du téléphone
  // ------------------------------------------------------------------

  /// Crée le compte. Il reste "pending" jusqu'à la saisie du code OTP :
  /// on ne change donc PAS le statut de connexion ici.
  Future<void> register({
    required String firstName,
    required String lastName,
    required String phone,
    String? email,
    required String password,
    required String passwordConfirmation,
    required int regionId,
  }) async {
    final result = await _repository.register(
      firstName: firstName,
      lastName: lastName,
      phone: phone,
      email: email,
      password: password,
      passwordConfirmation: passwordConfirmation,
      regionId: regionId,
    );
    // On garde le numéro tel que Laravel l'a normalisé (ex. +237690000001).
    _pendingPhone = result.user.phone;
    _debugOtp = result.otpDebug;
    notifyListeners();
  }

  /// Pour un compte existant mais non vérifié (cas d'une connexion refusée
  /// avec PHONE_NOT_VERIFIED) : on mémorise le numéro avant d'ouvrir l'écran
  /// du code.
  void startVerification(String phone) {
    _pendingPhone = phone;
    _debugOtp = null;
    notifyListeners();
  }

  /// Redemande un code par SMS pour le numéro en attente.
  Future<void> resendOtp() async {
    final phone = _pendingPhone;
    if (phone == null) return;
    _debugOtp = await _repository.sendOtp(phone);
    notifyListeners();
  }

  /// Vérifie le code saisi. S'il est bon, Laravel renvoie un jeton :
  /// l'utilisateur est directement connecté.
  Future<void> verifyOtp(String code) async {
    final phone = _pendingPhone;
    if (phone == null) return;
    _setSession(await _repository.verifyOtp(phone: phone, code: code));
  }

  /// Abandonne la vérification en cours (bouton "Modifier le numéro").
  void cancelVerification() {
    _pendingPhone = null;
    _debugOtp = null;
    notifyListeners();
  }

  // ------------------------------------------------------------------
  // Connexion, profil, déconnexion
  // ------------------------------------------------------------------

  Future<void> login({
    required String login, 
    required String password,
    bool remember = true,
    }) async {
    _setSession(
      await _repository.login(
        login: login, 
        password: password,
        remember: remember,
      ),);
  }

  /// Modifie le profil. Seuls les champs fournis sont envoyés.
  Future<void> updateProfile({
    String? firstName,
    String? lastName,
    String? email,
    int? regionId,
  }) async {
    _user = await _repository.updateProfile(
      firstName: firstName,
      lastName: lastName,
      email: email,
      regionId: regionId,
    );
    notifyListeners();
  }

  Future<void> logout() async {
    await _repository.logout();
    _setSession(null);
  }

  // ------------------------------------------------------------------
  // Interne
  // ------------------------------------------------------------------

  /// Met à jour la session : un utilisateur = connecté, null = déconnecté.
  /// On efface aussi toute vérification en cours.
  void _setSession(UserModel? user) {
    _user = user;
    _status =
        user == null ? AuthStatus.unauthenticated : AuthStatus.authenticated;
    _pendingPhone = null;
    _debugOtp = null;
    notifyListeners();
  }
}