import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:motosur/core/network/api_client.dart';
import 'package:motosur/core/router/app_router.dart';
import 'package:motosur/core/storage/token_storage.dart';
import 'package:motosur/core/theme/app_theme.dart';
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
    // écran pourra les récupérer avec context.read<...>().
    return MultiProvider(
      providers: [
        // 1) Le coffre du jeton, créé une seule fois pour toute l'application.
        Provider<TokenStorage>(create: (_) => TokenStorage()),

        // 2) Le client HTTP. Il a besoin du coffre ci-dessus : on le
        //    récupère avec context.read, c'est pourquoi l'ordre compte.
        Provider<ApiClient>(
          create: (context) =>
              ApiClient(tokenStorage: context.read<TokenStorage>()),
        ),
      ],
      // MaterialApp.router = une application Material dont la navigation
      // est gérée par go_router (notre AppRouter).
      child: MaterialApp.router(
        title: 'MotoSûr',
        debugShowCheckedModeBanner: false, // enlève le bandeau "DEBUG"
        theme: AppTheme.light, // le thème aux couleurs de la charte
        routerConfig: AppRouter.router, // la carte de navigation
        // builder entoure TOUS les écrans : c'est ici qu'on place la bannière
        // hors connexion, pour qu'elle apparaisse partout automatiquement.
        builder: (context, child) =>
            OfflineBanner(child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}