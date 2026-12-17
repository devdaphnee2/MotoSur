/// Une région du Cameroun (le client en choisit une à l'inscription).
///
/// La même forme { id, name } est renvoyée par GET /api/regions
/// et à l'intérieur du profil de l'utilisateur.
class RegionModel {
  final int id;
  final String name;

  const RegionModel({required this.id, required this.name});

  /// Fabrique une RegionModel à partir du JSON de l'API.
  /// "as num" puis ".toInt()" : on accepte un entier, qu'il arrive comme
  /// int ou comme double après l'analyse du JSON.
  factory RegionModel.fromJson(Map<String, dynamic> json) {
    return RegionModel(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
    );
  }
}