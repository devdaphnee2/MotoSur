import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:motosur/features/auth/presentation/login_screen.dart';
import 'package:motosur/features/auth/presentation/otp_screen.dart';
import 'package:motosur/features/auth/presentation/register_screen.dart';
import 'package:motosur/features/auth/providers/auth_provider.dart';
import 'package:motosur/features/health/presentation/health_screen.dart';

/// La carte de navigation de l'application.
///
/// Chaque écran a une "adresse" interne (comme une page web).
/// Pour aller quelque part : context.go(AppRouter.login).
class AppRouter {
  AppRouter._();

  // Les adresses sont regroupées ici pour éviter les fautes de frappe.
  static const String splash = '/'; // écran d'attente au démarrage
  static const String login = '/login';
  static const String register = '/register';
  static const String verifyOtp = '/verify-otp';
  static const String home = '/home';

  /// Les écrans accessibles SANS être connecté.
  static const Set<String> _publicRoutes = {login, register, verifyOtp};

  /// Construit le routeur. On lui donne l'AuthProvider pour qu'il
  /// connaisse l'état de la session.
  static GoRouter create(AuthProvider auth) {
    return GoRouter(
      initialLocation: splash,

      // À chaque notifyListeners() de l'AuthProvider (connexion,
      // déconnexion...), le routeur ré-exécute "redirect" et change d'écran.
      refreshListenable: auth,

      // redirect décide, pour CHAQUE navigation, s'il faut dévier vers
      // un autre écran. Renvoyer null veut dire "rien à changer".
      redirect: (context, state) {
        final location = state.matchedLocation;

        switch (auth.status) {
          // On vérifie encore le jeton conservé : on reste sur l'attente.
          case AuthStatus.unknown:
            return location == splash ? null : splash;

          // Personne n'est connecté : seuls les écrans publics sont permis.
          case AuthStatus.unauthenticated:
            // L'écran du code OTP n'a de sens que s'il y a un numéro à vérifier.
            if (location == verifyOtp && auth.pendingPhone == null) {
              return login;
            }
            return _publicRoutes.contains(location) ? null : login;

          // Quelqu'un est connecté : inutile de rester sur la connexion.
          case AuthStatus.authenticated:
            final isPublicOrSplash =
                _publicRoutes.contains(location) || location == splash;
            return isPublicOrSplash ? home : null;
        }
      },

      routes: [
        GoRoute(
          path: splash,
          builder: (context, state) => const _SplashScreen(),
        ),
        GoRoute(
          path: login,
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: register,
          builder: (context, state) => const RegisterScreen(),
        ),
        GoRoute(
          path: verifyOtp,
          builder: (context, state) => const OtpScreen(),
        ),
        // Provisoire : l'écran de test fait office d'accueil, en attendant
        // la coquille du client (Accueil, Courses, Historique, Paramètres).
        GoRoute(
          path: home,
          builder: (context, state) => const HealthScreen(),
        ),
      ],
    );
  }
}

/// Écran d'attente affiché pendant la vérification du jeton au démarrage.
class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}