import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';

import 'package:motosur/core/theme/app_theme.dart';

/// Enveloppe l'application et affiche une bande "Pas de connexion internet"
/// en haut de l'écran quand le téléphone est hors ligne.
///
/// Elle se place autour de TOUS les écrans (voir main.dart), donc on ne
/// la répète pas dans chaque écran.
class OfflineBanner extends StatefulWidget {
  /// L'application (le contenu) que la bannière entoure.
  final Widget child;

  const OfflineBanner({super.key, required this.child});

  @override
  State<OfflineBanner> createState() => _OfflineBannerState();
}

class _OfflineBannerState extends State<OfflineBanner> {
  // L'objet de connectivity_plus qui connaît l'état du réseau.
  final Connectivity _connectivity = Connectivity();

  // L'abonnement aux changements : il faut le fermer à la fin (dispose),
  // sinon il continuerait à écouter alors que l'écran n'existe plus.
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  // Vrai quand le téléphone n'a aucune connexion.
  bool _offline = false;

  @override
  void initState() {
    super.initState();
    // 1) Lire l'état du réseau tout de suite, au démarrage.
    _connectivity.checkConnectivity().then(_updateStatus);
    // 2) Puis écouter les changements (Wi-Fi coupé, mode avion...).
    _subscription = _connectivity.onConnectivityChanged.listen(_updateStatus);
  }

  /// Reçoit la liste des connexions actives (Wi-Fi, mobile...).
  /// Hors ligne = aucune connexion active, c'est-à-dire "none" partout.
  void _updateStatus(List<ConnectivityResult> results) {
    final offline = results.every((r) => r == ConnectivityResult.none);
    // On ne redessine que si l'état a vraiment changé.
    if (!mounted || offline == _offline) return;
    setState(() => _offline = offline);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // La bannière n'existe dans l'arbre que si on est hors ligne.
        if (_offline)
          Material(
            color: AppColors.textPrimary,
            // SafeArea garde le texte sous la barre d'état (heure, batterie).
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.wifi_off, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Pas de connexion internet',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        // Le reste de l'application occupe tout l'espace restant.
        // Quand la bannière est visible, elle gère déjà la zone de la barre
        // d'état : on dit donc à l'écran du dessous de ne pas la réserver
        // une deuxième fois (removeTop).
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: _offline,
            child: widget.child,
          ),
        ),
      ],
    );
  }
}