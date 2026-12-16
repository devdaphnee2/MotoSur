import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:motosur/core/config/app_config.dart';
import 'package:motosur/core/router/app_router.dart';
import 'package:motosur/core/theme/app_theme.dart';
import 'package:motosur/core/theme/theme_controller.dart';
import 'package:motosur/features/auth/models/user_model.dart';
import 'package:motosur/features/auth/providers/auth_provider.dart';
import 'package:motosur/shared/widgets/muted_text.dart';

/// Onglet "Paramètres" : en-tête du profil, puis des sections de réglages.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  /// Le nom du thème affiché dans la ligne "Thème".
  static String _themeLabel(ThemeMode mode) => switch (mode) {
        ThemeMode.light => 'Clair',
        ThemeMode.dark => 'Sombre',
        ThemeMode.system => 'Système',
      };

  /// Fenêtre de choix du thème : le changement est immédiat.
  void _chooseTheme(BuildContext context) {
    final controller = context.read<ThemeController>();

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Thème',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ),
            // (valeur, libellé, icône) pour chaque choix.
            for (final option in const [
              (ThemeMode.light, 'Clair', Icons.light_mode_outlined),
              (ThemeMode.dark, 'Sombre', Icons.dark_mode_outlined),
              (
                ThemeMode.system,
                'Système (suit le téléphone)',
                Icons.phone_android,
              ),
            ])
              ListTile(
                leading: Icon(option.$3),
                title: Text(option.$2),
                trailing: controller.mode == option.$1
                    ? const Icon(Icons.check, color: AppColors.orange)
                    : null,
                onTap: () {
                  controller.setMode(option.$1);
                  Navigator.of(sheetContext).pop();
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  /// Fenêtre de choix de la langue. L'anglais arrivera avec la traduction
  /// complète de l'application : on l'annonce, sans le proposer à moitié.
  void _chooseLanguage(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Langue',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ),
            ListTile(
              title: const Text('Français'),
              trailing: const Icon(Icons.check, color: AppColors.orange),
              onTap: () => Navigator.of(sheetContext).pop(),
            ),
            const ListTile(
              enabled: false,
              title: Text('English'),
              trailing: MutedText('Bientôt', fontSize: 12),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  /// Demande une confirmation avant de déconnecter.
  Future<void> _confirmLogout(BuildContext context) async {
    // On récupère le provider AVANT l'attente du dialogue.
    final auth = context.read<AuthProvider>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Êtes-vous sûr de vouloir vous déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Oui'),
          ),
        ],
      ),
    );

    // Le routeur ouvrira la connexion tout seul après la déconnexion.
    if (confirmed == true) await auth.logout();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    // watch : la valeur affichée sur la ligne "Thème" suit le choix.
    final themeMode = context.watch<ThemeController>().mode;

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _ProfileHeader(user: user),

        _Section(
          title: 'Compte',
          tiles: [
            _SettingsTile(
              icon: Icons.person_outline,
              label: 'Mon profil',
              onTap: () => context.push(AppRouter.profile),
            ),
            const _SettingsTile(
              icon: Icons.contact_phone_outlined,
              label: "Contacts d'urgence",
              soon: true,
            ),
          ],
        ),

        _Section(
          title: 'Préférences',
          tiles: [
            _SettingsTile(
              icon: Icons.brightness_6_outlined,
              label: 'Thème',
              value: _themeLabel(themeMode),
              onTap: () => _chooseTheme(context),
            ),
            _SettingsTile(
              icon: Icons.language,
              label: 'Langue',
              value: 'Français',
              onTap: () => _chooseLanguage(context),
            ),
            const _SettingsTile(
              icon: Icons.notifications_none,
              label: 'Notifications',
              soon: true,
            ),
          ],
        ),

        const _Section(
          title: 'Assistance',
          tiles: [
            _SettingsTile(
              icon: Icons.help_outline,
              label: "Centre d'aide",
              soon: true,
            ),
            _SettingsTile(
              icon: Icons.support_agent,
              label: 'Contacter le support',
              soon: true,
            ),
          ],
        ),

        const _Section(
          title: 'À propos',
          tiles: [
            _SettingsTile(
              icon: Icons.description_outlined,
              label: "Conditions d'utilisation",
              soon: true,
            ),
            _SettingsTile(
              icon: Icons.privacy_tip_outlined,
              label: 'Politique de confidentialité',
              soon: true,
            ),
            _SettingsTile(
              icon: Icons.info_outline,
              label: 'Version',
              value: AppConfig.appVersion,
            ),
          ],
        ),

        _Section(
          tiles: [
            _SettingsTile(
              icon: Icons.logout,
              label: 'Déconnexion',
              destructive: true,
              onTap: () => _confirmLogout(context),
            ),
          ],
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

/// L'en-tête : dégradé bleu, avatar rond, nom et région.
class _ProfileHeader extends StatelessWidget {
  final UserModel? user;

  const _ProfileHeader({required this.user});

  /// Les initiales (ex. "DT" pour Daphnee Towa).
  String get _initials {
    final first = user?.firstName ?? '';
    final last = user?.lastName ?? '';
    return '${first.isNotEmpty ? first[0] : ''}'
            '${last.isNotEmpty ? last[0] : ''}'
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final region = user?.region?.name;

    // AnnotatedRegion : l'heure et la batterie du téléphone s'affichent en
    // blanc, lisibles sur le fond bleu foncé de l'en-tête.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0B2545), Color(0xFF1D4E89)],
          ),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
        ),
        // On ajoute la hauteur de la barre d'état, car il n'y a pas de AppBar.
        padding: EdgeInsets.fromLTRB(
          24,
          MediaQuery.paddingOf(context).top + 28,
          24,
          28,
        ),
        child: Column(
          children: [
            // Avatar : cercle blanc autour d'un cercle orange avec les initiales.
            Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: CircleAvatar(
                radius: 40,
                backgroundColor: AppColors.orange,
                child: Text(
                  _initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              user?.fullName ?? '',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (region != null) ...[
              const SizedBox(height: 4),
              Text(
                '$region, Cameroun',
                style: const TextStyle(color: Colors.white70),
              ),
            ],
            const SizedBox(height: 2),
            Text(
              user?.phone ?? '',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

/// Un bloc de réglages : un titre, puis une carte contenant les lignes.
class _Section extends StatelessWidget {
  final String? title;
  final List<Widget> tiles;

  const _Section({this.title, required this.tiles});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                title!.toUpperCase(),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          Card(
            elevation: 0,
            margin: EdgeInsets.zero,
            color: scheme.surface,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: scheme.outlineVariant),
            ),
            child: Column(
              children: [
                // Un séparateur entre deux lignes (mais pas avant la première).
                for (var i = 0; i < tiles.length; i++) ...[
                  if (i > 0)
                    Divider(height: 1, indent: 68, color: scheme.outlineVariant),
                  tiles[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Une ligne de réglage.
///  - [onTap]       : ce qui se passe au toucher (null = ligne d'information)
///  - [value]       : la valeur actuelle affichée à droite
///  - [soon]        : fonction pas encore disponible (grisée, "Bientôt")
///  - [destructive] : action sensible, affichée en rouge (déconnexion)
class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;
  final bool soon;
  final bool destructive;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.label,
    this.value,
    this.soon = false,
    this.destructive = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final Color accent = destructive
        ? scheme.error
        : (soon ? scheme.onSurfaceVariant : scheme.primary);

    // Ce qui s'affiche à droite de la ligne.
    Widget? trailing;
    if (soon) {
      trailing = const MutedText('Bientôt', fontSize: 12);
    } else if (onTap != null && !destructive) {
      trailing = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null) MutedText(value!),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
        ],
      );
    } else if (value != null) {
      trailing = MutedText(value!);
    }

    return ListTile(
      leading: _IconBadge(icon: icon, color: accent),
      title: Text(
        label,
        style: TextStyle(
          color: destructive
              ? scheme.error
              : (soon ? scheme.onSurfaceVariant : null),
        ),
      ),
      trailing: trailing,
      onTap: soon ? null : onTap,
    );
  }
}

/// La pastille colorée autour de l'icône d'une ligne.
class _IconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _IconBadge({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withAlpha(30), // la même couleur, très transparente
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 20, color: color),
    );
  }
}