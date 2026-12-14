import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:motosur/core/network/api_client.dart';
import 'package:motosur/core/router/app_router.dart';
import 'package:motosur/core/storage/token_storage.dart';
import 'package:motosur/core/theme/app_theme.dart';
import 'package:motosur/features/auth/data/auth_repository.dart';
import 'package:motosur/features/auth/providers/auth_provider.dart';
import 'package:motosur/shared/widgets/offline_banner.dart';

/// Point d'entrée : Flutter démarre l'application ici.
void main() {
  runApp(const MotoSurApp());
}

/// La racine de l'application : elle assemble les "services" communs,
/// le thème et le routeur.
class MotoSurApp extends StatelessWidget {
  const MotoSurApp({super.key});

  @override
  Widget build(BuildContext context) {
    // MultiProvider "met à disposition" des objets partagés : n'importe quel
    // écran pourra les récupérer avec context.read<...>() ou context.watch<...>().
    // L'ORDRE COMPTE : chaque objet peut utiliser ceux qui sont au-dessus.
    return MultiProvider(
      providers: [
        // 1) Le coffre du jeton.
        Provider<TokenStorage>(create: (_) => TokenStorage()),

        // 2) Le client HTTP (utilise le coffre).
        Provider<ApiClient>(
          create: (context) =>
              ApiClient(tokenStorage: context.read<TokenStorage>()),
        ),

        // 3) Le dépôt d'authentification (utilise le client et le coffre).
        Provider<AuthRepository>(
          create: (context) => AuthRepository(
            api: context.read<ApiClient>(),
            tokenStorage: context.read<TokenStorage>(),
          ),
        ),

        // 4) L'état de connexion. ChangeNotifierProvider (et non Provider)
        //    car cet objet PRÉVIENT les écrans quand il change.
        //    Les ".." lancent restoreSession() dès la création : l'application
        //    vérifie le jeton conservé dès son démarrage.
        ChangeNotifierProvider<AuthProvider>(
          create: (context) =>
              AuthProvider(repository: context.read<AuthRepository>())
                ..restoreSession(),
        ),
      ],
      child: MaterialApp.router(
        title: 'MotoSûr',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: AppRouter.router,
        // La bannière "hors connexion" entoure tous les écrans.
        builder: (context, child) =>
            OfflineBanner(child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}