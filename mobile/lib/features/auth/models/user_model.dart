import 'package:motosur/features/auth/models/region_model.dart';

/// L'utilisateur connecté, tel que le renvoie l'API (UserResource de Laravel).
///
/// Rappel : le mot de passe n'est JAMAIS renvoyé par l'API, donc il n'existe
/// pas ici.
class UserModel {
  final int id;
  final String firstName;
  final String lastName;
  final String phone;

  /// "String?" : peut être null (l'e-mail est facultatif).
  final String? email;
  final RegionModel? region;

  /// "pending" (téléphone non vérifié), "active" ou "suspended".
  final String status;
  final bool phoneVerified;

  /// Ex. ["client"] ou ["driver"] : un utilisateur n'a qu'un seul rôle.
  final List<String> roles;

  /// Les droits détaillés. Le serveur les contrôle de toute façon :
  /// côté application, ils ne servent qu'à afficher ou cacher un menu.
  final List<String> permissions;
  final bool isPresident;
  final int? syndicatId;

  const UserModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.phone,
    this.email,
    this.region,
    required this.status,
    required this.phoneVerified,
    required this.roles,
    required this.permissions,
    required this.isPresident,
    this.syndicatId,
  });

  /// Nom complet à afficher à l'écran.
  String get fullName => '$firstName $lastName'.trim();

  /// Raccourcis pour tester le rôle.
  bool get isClient => roles.contains('client');
  bool get isDriver => roles.contains('driver');

  /// Vrai si l'utilisateur possède ce droit (ex. "stats.view").
  bool hasPermission(String permission) => permissions.contains(permission);

  /// Fabrique un UserModel à partir du JSON de l'API.
  factory UserModel.fromJson(Map<String, dynamic> json) {
    // La région est un objet ou null.
    final regionJson = json['region'];

    return UserModel(
      id: (json['id'] as num).toInt(),
      firstName: json['first_name'] as String,
      lastName: json['last_name'] as String,
      phone: json['phone'] as String,
      email: json['email'] as String?,
      region: regionJson is Map<String, dynamic>
          ? RegionModel.fromJson(regionJson)
          : null,
      status: json['status'] as String,
      phoneVerified: json['phone_verified'] as bool? ?? false,
      // "?? []" : si la liste est absente, on prend une liste vide.
      roles: List<String>.from(json['roles'] as List? ?? []),
      permissions: List<String>.from(json['permissions'] as List? ?? []),
      isPresident: json['is_president'] as bool? ?? false,
      syndicatId: (json['syndicat_id'] as num?)?.toInt(),
    );
  }
}