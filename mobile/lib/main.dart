import 'package:go_router/go_router.dart';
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

/// La racine de l'application : elle met à disposition les "services"
/// communs. L'affichage est dans _MotoSurView, plus bas.
class MotoSurApp extends StatelessWidget {
  const MotoSurApp({super.key});

  @override
  Widget build(BuildContext context) {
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

        // 4) L'état de connexion. Les ".." lancent restoreSession() dès la
        //    création : on vérifie le jeton conservé au démarrage.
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
/// le routeur doit être créé UNE SEULE FOIS. S'il était créé dans build(),
/// il serait reconstruit à chaque changement et l'application reviendrait
/// sans cesse à son écran de départ.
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
    // Le routeur reçoit l'AuthProvider pour réagir à la connexion.
    _router = AppRouter.create(context.read<AuthProvider>());
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'MotoSûr',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: _router,
      // La bannière "hors connexion" entoure tous les écrans.
      builder: (context, child) =>
          OfflineBanner(child: child ?? const SizedBox.shrink()),
    );
  }
}