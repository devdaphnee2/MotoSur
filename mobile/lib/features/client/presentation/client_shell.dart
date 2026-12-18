import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:motosur/features/auth/providers/auth_provider.dart';
import 'package:motosur/features/client/presentation/settings/settings_screen.dart';
import 'package:motosur/shared/widgets/muted_text.dart';

/// La "coquille" du client : barre de navigation du bas avec ses quatre menus.
/// Les écrans Accueil, Courses et Historique sont vides pour l'instant : ils
/// seront remplis par les tâches suivantes (T16, T19...).
class ClientShell extends StatefulWidget {
  const ClientShell({super.key});

  @override
  State<ClientShell> createState() => _ClientShellState();
}

class _ClientShellState extends State<ClientShell> {
  int _index = 0; // numéro de l'onglet affiché (0 = Accueil)

  static const _titles = ['MotoSûr', 'Courses', 'Historique', 'Paramètres'];

  @override
  Widget build(BuildContext context) {
    final firstName = context.watch<AuthProvider>().user?.firstName ?? '';

    return Scaffold(
      // Pas de barre du haut sur Paramètres : l'en-tête en dégradé la remplace.
      appBar: _index == 3 ? null : AppBar(title: Text(_titles[_index])),
      // IndexedStack garde les quatre onglets en mémoire.
      body: IndexedStack(
        index: _index,
        children: [
          _EmptyTab(
            icon: Icons.home_outlined,
            title: 'Bonjour $firstName',
            message: 'La réservation d\u2019une course arrive bientôt.',
          ),
          const _EmptyTab(
            icon: Icons.two_wheeler,
            title: 'Aucune course en cours',
            message: 'Vos courses en cours s\u2019afficheront ici.',
          ),
          const _EmptyTab(
            icon: Icons.history,
            title: 'Aucune course pour le moment',
            message: 'Votre historique s\u2019affichera ici.',
          ),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.two_wheeler_outlined),
            selectedIcon: Icon(Icons.two_wheeler),
            label: 'Courses',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            selectedIcon: Icon(Icons.history),
            label: 'Historique',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Paramètres',
          ),
        ],
      ),
    );
  }
}

/// Un onglet vide : icône, titre et petit texte d'explication.
class _EmptyTab extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _EmptyTab({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Couleur principale du thème : bleu nuit en clair, bleu clair en sombre.
            Icon(icon, size: 64, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            MutedText(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}