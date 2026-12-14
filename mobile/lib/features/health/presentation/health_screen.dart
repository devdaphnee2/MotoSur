import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:motosur/core/network/api_client.dart';
import 'package:motosur/core/network/api_exception.dart';
import 'package:motosur/core/theme/app_theme.dart';
import 'package:motosur/features/auth/providers/auth_provider.dart';

/// Écran de test : vérifie que l'application arrive à joindre l'API Laravel.
/// Provisoirement, il sert aussi d'accueil après la connexion.
class HealthScreen extends StatefulWidget {
  const HealthScreen({super.key});

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen> {
  bool _loading = true; // vrai tant qu'on attend la réponse de l'API
  String? _serverTime; // l'heure renvoyée par l'API si tout va bien
  String? _error; // le message d'erreur à afficher, sinon null

  @override
  void initState() {
    super.initState();
    _checkApi();
  }

  /// Appelle GET /api/health et met l'écran à jour selon le résultat.
  Future<void> _checkApi() async {
    final api = context.read<ApiClient>();

    setState(() {
      _loading = true;
      _error = null;
      _serverTime = null;
    });

    try {
      final data = await api.get('/health');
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
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // watch : l'écran se redessine si l'utilisateur change (ex. profil modifié).
    final user = context.watch<AuthProvider>().user;

    return Scaffold(
      appBar: AppBar(
        // Le nom de la personne connectée prouve que la connexion a marché.
        title: Text(user?.fullName ?? 'MotoSûr'),
        actions: [
          IconButton(
            tooltip: 'Se déconnecter',
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthProvider>().logout(),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _loading ? const CircularProgressIndicator() : _buildResult(),
        ),
      ),
    );
  }

  /// Le contenu affiché une fois la réponse reçue.
  Widget _buildResult() {
    final bool ok = _error == null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          ok ? Icons.check_circle : Icons.error,
          size: 72,
          color: ok ? AppColors.success : AppColors.sosRed,
        ),
        const SizedBox(height: 16),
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
        OutlinedButton(
          onPressed: _checkApi,
          child: const Text('Réessayer'),
        ),
      ],
    );
  }
}