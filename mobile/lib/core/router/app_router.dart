import 'package:go_router/go_router.dart';

import 'package:motosur/features/health/presentation/health_screen.dart';

/// La carte de navigation de l'application.
///
/// Chaque écran a une "adresse" interne (comme une page web).
/// Pour aller quelque part, on écrira context.go('/health').
class AppRouter {
  AppRouter._();

  // Les adresses sont regroupées ici pour éviter les fautes de frappe.
  static const String health = '/health';

  /// L'objet que main.dart donnera à l'application.
  static final GoRouter router = GoRouter(
    // Premier écran affiché au lancement.
    // Pour T02, c'est l'écran de test de l'API.
    initialLocation: health,
    routes: [
      GoRoute(
        path: health,
        // builder = "quel écran afficher pour cette adresse".
        builder: (context, state) => const HealthScreen(),
      ),
    ],
  );
}