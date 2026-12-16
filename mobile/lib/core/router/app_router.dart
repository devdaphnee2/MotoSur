import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:motosur/features/auth/presentation/login_screen.dart';
import 'package:motosur/features/auth/presentation/otp_screen.dart';
import 'package:motosur/features/auth/presentation/register_screen.dart';
import 'package:motosur/features/auth/providers/auth_provider.dart';
import 'package:motosur/features/client/presentation/client_shell.dart';
import 'package:motosur/features/client/presentation/settings/profile_screen.dart';
import 'package:motosur/shared/widgets/soft_background.dart';

/// La carte de navigation de l'application.
class AppRouter {
  AppRouter._();

  static const String splash = '/'; // écran d'attente au démarrage
  static const String login = '/login';
  static const String register = '/register';
  static const String verifyOtp = '/verify-otp';
  static const String home = '/home'; // la coquille du client
  static const String profile = '/profile';

  /// Les écrans accessibles SANS être connecté.
  static const Set<String> _publicRoutes = {login, register, verifyOtp};

  static GoRouter create(AuthProvider auth) {
    return GoRouter(
      initialLocation: splash,
      refreshListenable: auth,
      redirect: (context, state) {
        final location = state.matchedLocation;

        switch (auth.status) {
          case AuthStatus.unknown:
            return location == splash ? null : splash;

          case AuthStatus.unauthenticated:
            if (location == verifyOtp && auth.pendingPhone == null) {
              return login;
            }
            return _publicRoutes.contains(location) ? null : login;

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
          builder: (context, state) =>
              const SoftBackground(child: LoginScreen()),
        ),
        GoRoute(
          path: register,
          builder: (context, state) =>
              const SoftBackground(child: RegisterScreen()),
        ),
        GoRoute(
          path: verifyOtp,
          builder: (context, state) => const OtpScreen(),
        ),
        GoRoute(
          path: home,
          builder: (context, state) => const ClientShell(),
        ),
        GoRoute(
          path: profile,
          builder: (context, state) => const ProfileScreen(),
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