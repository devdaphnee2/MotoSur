import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:motosur/core/network/api_exception.dart';
import 'package:motosur/core/router/app_router.dart';
import 'package:motosur/core/theme/app_theme.dart';
import 'package:motosur/features/auth/providers/auth_provider.dart';

/// Écran de connexion du client (téléphone + mot de passe).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Style d'un message d'erreur INVISIBLE (taille 0, hauteur 0) : il met le
  // champ en rouge sans afficher de texte ni réserver de place.
  static const _hiddenErrorStyle = TextStyle(fontSize: 0, height: 0);

  // La clé du formulaire : elle permet de lancer la validation des champs.
  final _formKey = GlobalKey<FormState>();

  // Les contrôleurs lisent ce que l'utilisateur a tapé.
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _loading = false; // vrai pendant l'appel à l'API
  bool _hidePassword = true; // masque ou affiche le mot de passe

  // --- Les trois sortes d'erreurs venant du SERVEUR ---

  // 1) Erreur propre à UN champ (ex. validation Laravel sur le téléphone).
  String? _phoneError;
  String? _passwordError;

  // 2) Identifiants incorrects : concerne les DEUX champs à la fois.
  //    Les deux deviennent rouges, le message n'est écrit qu'une fois.
  String? _credentialsError;

  // 3) Erreur qui ne concerne aucun champ (réseau coupé, compte suspendu...).
  String? _generalError;

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Décide où afficher une erreur du serveur.
  void _applyError(ApiException e) {
    // Mauvais numéro OU mauvais mot de passe : on ne dit jamais lequel.
    if (e.errorCode == ApiErrorCode.invalidCredentials) {
      _credentialsError = e.message;
      return;
    }

    // Erreurs de validation signalées par Laravel champ par champ.
    if (e.type == ApiErrorType.validation) {
      _phoneError = e.fieldError('login');
      _passwordError = e.fieldError('password');
      if (_phoneError != null || _passwordError != null) return;
    }

    // Tout le reste : message général.
    _generalError = e.message;
  }

  Future<void> _submit() async {
    // 1) Valider les champs : si un champ est faux, il affiche son erreur.
    if (!_formKey.currentState!.validate()) return;

    // On récupère l'AuthProvider AVANT les "await".
    final auth = context.read<AuthProvider>();
    final phone = _phoneController.text.replaceAll(' ', '');

    // On efface toutes les erreurs de la tentative précédente.
    setState(() {
      _loading = true;
      _phoneError = null;
      _passwordError = null;
      _credentialsError = null;
      _generalError = null;
    });

    try {
      // 2) Appel à l'API. En cas de succès, l'AuthProvider passe en
      //    "authenticated" et le routeur ouvre l'accueil tout seul.
      await auth.login(login: phone, password: _passwordController.text);
    } on ApiException catch (e) {
      if (!mounted) return;

      // Compte créé mais téléphone jamais vérifié : on envoie un nouveau code
      // et on ouvre l'écran de saisie du code.
      if (e.errorCode == ApiErrorCode.phoneNotVerified) {
        auth.startVerification(phone);
        try {
          await auth.resendOtp();
        } on ApiException {
          // Pas grave : l'écran du code permettra de le redemander.
        }
        if (mounted) context.go(AppRouter.verifyOtp);
        return;
      }

      setState(() => _applyError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Vrai si les identifiants ont été refusés : les deux champs sont rouges.
    final hasCredentialsError = _credentialsError != null;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 32),
                const Text(
                  'MotoSûr',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                const Text(
                  'Roulez en confiance.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 40),
                const Text(
                  'Connexion',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),

                // Numéro de téléphone
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  // On n'autorise que chiffres, espaces et "+".
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
                  ],
                  // Dès que l'utilisateur retape, les erreurs du serveur
                  // disparaissent (les deux champs redeviennent normaux).
                  onChanged: (_) {
                    if (_phoneError != null || _credentialsError != null) {
                      setState(() {
                        _phoneError = null;
                        _credentialsError = null;
                      });
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Numéro de téléphone',
                    hintText: '6 XX XX XX XX',
                    prefixText: '+237 ',
                    // Son erreur à lui, sinon un message INVISIBLE (un espace)
                    // qui met le champ en rouge quand les identifiants sont
                    // refusés. Le vrai message est écrit sous le mot de passe.
                    errorText:
                        _phoneError ?? (hasCredentialsError ? ' ' : null),
                    errorStyle: (_phoneError == null && hasCredentialsError)
                        ? _hiddenErrorStyle
                        : null,
                  ),
                  validator: (value) {
                    final digits =
                        (value ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                    if (digits.length < 8) {
                      return 'Entrez un numéro valide (8 chiffres minimum).';
                    }
                    return null; // null = le champ est correct
                  },
                ),
                const SizedBox(height: 16),

                // Mot de passe
                TextFormField(
                  controller: _passwordController,
                  obscureText: _hidePassword,
                  textInputAction: TextInputAction.done,
                  // "Entrée" sur le clavier lance aussi la connexion.
                  onFieldSubmitted: (_) => _submit(),
                  onChanged: (_) {
                    if (_passwordError != null || _credentialsError != null) {
                      setState(() {
                        _passwordError = null;
                        _credentialsError = null;
                      });
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Mot de passe',
                    // C'est ICI que s'affiche le message "Identifiants
                    // incorrects." : une seule fois, sous le dernier champ.
                    errorText: _passwordError ?? _credentialsError,
                    suffixIcon: IconButton(
                      tooltip: _hidePassword ? 'Afficher' : 'Masquer',
                      icon: Icon(
                        _hidePassword ? Icons.visibility : Icons.visibility_off,
                      ),
                      onPressed: () =>
                          setState(() => _hidePassword = !_hidePassword),
                    ),
                  ),
                  validator: (value) => (value == null || value.isEmpty)
                      ? 'Entrez votre mot de passe.'
                      : null,
                ),
                const SizedBox(height: 16),

                // Erreur générale : juste au-dessus du bouton.
                if (_generalError != null) ...[
                  Text(
                    _generalError!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.sosRed),
                  ),
                  const SizedBox(height: 12),
                ],

                // Bouton : désactivé et remplacé par un cercle pendant l'appel.
                FilledButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : const Text('Se connecter'),
                ),
                const SizedBox(height: 16),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Pas de compte ?'),
                    TextButton(
                      // L'écran d'inscription sera créé à l'étape suivante.
                      onPressed: () => context.go(AppRouter.register),
                      child: const Text('Créer un compte'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}