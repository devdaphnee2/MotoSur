import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:motosur/core/network/api_client.dart';
import 'package:motosur/core/network/api_exception.dart';
import 'package:motosur/core/theme/app_theme.dart';

/// Écran de test : vérifie que l'application arrive à joindre l'API Laravel.
///
/// StatefulWidget = un écran dont l'affichage CHANGE au cours du temps
/// (ici : chargement -> succès ou erreur). Il garde son état dans la
/// classe _HealthScreenState ci-dessous.
class HealthScreen extends StatefulWidget {
  const HealthScreen({super.key});

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen> {
  // --- L'état de l'écran : ces 3 variables décident de ce qu'on affiche ---
  bool _loading = true; // vrai tant qu'on attend la réponse de l'API
  String? _serverTime; // l'heure renvoyée par l'API si tout va bien
  String? _error; // le message d'erreur à afficher, sinon null

  // initState s'exécute UNE fois, quand l'écran est créé.
  @override
  void initState() {
    super.initState();
    _checkApi();
  }

  /// Appelle GET /api/health et met l'écran à jour selon le résultat.
  Future<void> _checkApi() async {
    // On récupère l'ApiClient fourni plus haut dans l'application
    // (on le branchera dans main.dart). On le fait AVANT le premier await.
    final api = context.read<ApiClient>();

    // setState dit à Flutter : "des valeurs ont changé, redessine l'écran".
    setState(() {
      _loading = true;
      _error = null;
      _serverTime = null;
    });

    try {
      // L'ApiClient renvoie directement le contenu du champ "data" :
      // ici { "status": "ok", "time": "2026-12-10T09:10:07+00:00" }
      final data = await api.get('/health');

      // Si l'écran a été fermé pendant l'attente, on ne fait rien.
      if (!mounted) return;

      setState(() {
        _loading = false;
        if (data is Map && data['status'] == 'ok') {
          _serverTime = data['time']?.toString();
        } else {
          _error = 'Réponse inattendue du serveur.';
        }
      });
    } on ApiException catch (e) {
      // Toutes les erreurs arrivent ici sous la forme d'une ApiException
      // avec un message déjà clair, grâce à api_exception.dart.
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MotoSûr')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          // Pendant le chargement : un cercle qui tourne.
          // Sinon : le résultat (succès ou erreur).
          child: _loading ? const CircularProgressIndicator() : _buildResult(),
        ),
      ),
    );
  }

  /// Le contenu affiché une fois la réponse reçue.
  Widget _buildResult() {
    final bool ok = _error == null;

    return Column(
      mainAxisSize: MainAxisSize.min, // la colonne ne prend que la place utile
      children: [
        // Icône verte si succès, rouge si erreur.
        Icon(
          ok ? Icons.check_circle : Icons.error,
          size: 72,
          color: ok ? AppColors.success : AppColors.sosRed,
        ),
        const SizedBox(height: 16), // un espace vertical de 16
        Text(
          ok ? 'API connectée' : 'API injoignable',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(
          ok ? 'Réponse du serveur : $_serverTime' : _error!,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 24),
        // Le bouton reprend le style défini dans app_theme.dart
        // (contour bleu nuit, 52 de haut, coins arrondis).
        OutlinedButton(
          onPressed: _checkApi,
          child: const Text('Réessayer'),
        ),
      ],
    );
  }
}