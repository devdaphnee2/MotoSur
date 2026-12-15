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

  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _loading = false; // vrai pendant l'appel à l'API
  bool _hidePassword = true; // masque ou affiche le mot de passe

  // Erreurs du SERVEUR :
  // 1) propre à un champ (validation Laravel)
  String? _phoneError;
  String? _passwordError;
  // 2) identifiants incorrects : concerne les DEUX champs à la fois
  String? _credentialsError;
  // 3) aucune relation avec un champ (réseau coupé, compte suspendu...)
  String? _generalError;

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Message temporaire en bas de l'écran pour les fonctions à venir.
  void _comingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature : bientôt disponible.')),
    );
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
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // --- Logo de l'application ---
                Center(
                  child: Image.asset(
                    'assets/images/logo.png',
                    height: 120,
                    // Si le fichier est introuvable, on affiche un pictogramme
                    // au lieu de faire planter l'écran.
                    errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.two_wheeler,
                      size: 72,
                      color: AppColors.orange,
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                const Text(
                  'Connexion',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Connectez-vous à votre compte',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 24),

                // --- Numéro de téléphone ---
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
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
                    prefixIcon: const Icon(Icons.phone_outlined),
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

                // --- Mot de passe ---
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
                    prefixIcon: const Icon(Icons.lock_outline),
                    // C'est ICI que s'affiche "Identifiants incorrects." :
                    // une seule fois, sous le dernier champ.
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

                // --- Mot de passe oublié (à brancher plus tard) ---
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => _comingSoon('Mot de passe oublié'),
                    child: const Text('Mot de passe oublié ?'),
                  ),
                ),

                // Erreur générale : juste au-dessus du bouton.
                if (_generalError != null) ...[
                  Text(
                    _generalError!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.sosRed),
                  ),
                  const SizedBox(height: 12),
                ],

                // --- Bouton principal (orange, défini dans le thème) ---
                FilledButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Se connecter'),
                ),
                const SizedBox(height: 20),

                // --- Séparateur "ou" ---
                const Row(
                  children: [
                    Expanded(child: Divider()),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'ou',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                    Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 20),

                // --- Google (fonctionnalité prévue plus tard) ---
                OutlinedButton(
                  onPressed: _loading
                      ? null
                      : () => _comingSoon('Connexion avec Google'),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'G',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.info,
                        ),
                      ),
                      SizedBox(width: 12),
                      Text('Continuer avec Google'),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // --- Création de compte ---
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Pas de compte ?'),
                    TextButton(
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