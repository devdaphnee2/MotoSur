import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:motosur/core/network/api_client.dart';
import 'package:motosur/core/router/app_router.dart';
import 'package:motosur/core/storage/preferences_storage.dart';
import 'package:motosur/core/storage/token_storage.dart';
import 'package:motosur/core/theme/app_theme.dart';
import 'package:motosur/core/theme/theme_controller.dart';
import 'package:motosur/features/auth/data/auth_repository.dart';
import 'package:motosur/features/auth/providers/auth_provider.dart';
import 'package:motosur/shared/widgets/offline_banner.dart';

/// Point d'entrée : Flutter démarre l'application ici.
void main() {
  runApp(const MotoSurApp());
}

/// La racine de l'application : elle met à disposition les "services"
/// communs. L'affichage est dans _MotoSurView, plus bas.
class MotoSurApp extends StatelessWidget {
  const MotoSurApp({super.key});

  @override
  Widget build(BuildContext context) {
    // L'ORDRE COMPTE : chaque objet peut utiliser ceux qui sont au-dessus.
    return MultiProvider(
      providers: [
        // 1) Les coffres : jeton de connexion et préférences.
        Provider<TokenStorage>(create: (_) => TokenStorage()),
        Provider<PreferencesStorage>(create: (_) => PreferencesStorage()),

        // 2) Le thème choisi. Les ".." lancent load() dès la création :
        //    on relit le choix enregistré au démarrage.
        ChangeNotifierProvider<ThemeController>(
          create: (context) =>
              ThemeController(storage: context.read<PreferencesStorage>())
                ..load(),
        ),

        // 3) Le client HTTP (utilise le coffre du jeton).
        Provider<ApiClient>(
          create: (context) =>
              ApiClient(tokenStorage: context.read<TokenStorage>()),
        ),

        // 4) Le dépôt d'authentification.
        Provider<AuthRepository>(
          create: (context) => AuthRepository(
            api: context.read<ApiClient>(),
            tokenStorage: context.read<TokenStorage>(),
          ),
        ),

        // 5) L'état de connexion (vérifie le jeton conservé au démarrage).
        ChangeNotifierProvider<AuthProvider>(
          create: (context) =>
              AuthProvider(repository: context.read<AuthRepository>())
                ..restoreSession(),
        ),
      ],
      child: const _MotoSurView(),
    );
  }
}

/// L'application visible. C'est un StatefulWidget pour une raison précise :
/// le routeur doit être créé UNE SEULE FOIS.
class _MotoSurView extends StatefulWidget {
  const _MotoSurView();

  @override
  State<_MotoSurView> createState() => _MotoSurViewState();
}

class _MotoSurViewState extends State<_MotoSurView> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = AppRouter.create(context.read<AuthProvider>());
  }

  @override
  Widget build(BuildContext context) {
    // watch : l'application se redessine quand le thème change.
    final themeMode = context.watch<ThemeController>().mode;

    return MaterialApp.router(
      title: 'MotoSûr',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode, // clair, sombre ou celui du téléphone
      routerConfig: _router,
      builder: (context, child) =>
          OfflineBanner(child: child ?? const SizedBox.shrink()),
    );
  }
}