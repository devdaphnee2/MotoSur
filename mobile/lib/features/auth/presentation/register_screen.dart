import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:motosur/core/network/api_exception.dart';
import 'package:motosur/core/router/app_router.dart';
import 'package:motosur/core/theme/app_theme.dart';
import 'package:motosur/features/auth/data/auth_repository.dart';
import 'package:motosur/features/auth/models/region_model.dart';
import 'package:motosur/features/auth/providers/auth_provider.dart';

/// Écran de création de compte du client.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  // Un contrôleur par champ de texte.
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  // --- Les régions (chargées depuis GET /api/regions) ---
  List<RegionModel> _regions = [];
  bool _loadingRegions = true;
  String? _regionsError;
  int? _regionId; // la région choisie

  bool _loading = false; // vrai pendant l'envoi du formulaire
  bool _hidePassword = true;

  // Case "J'accepte les conditions" : obligatoire.
  bool _acceptedTerms = false;
  String? _termsError;

  // Erreurs du SERVEUR, rangées par champ. La clé est le nom du champ côté
  // Laravel : "phone", "email"... Une clé absente = pas d'erreur.
  final Map<String, String> _errors = {};

  // Erreur qui ne concerne aucun champ (réseau coupé, trop de tentatives...).
  String? _generalError;

  @override
  void initState() {
    super.initState();
    _loadRegions();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  /// Charge la liste des régions. Rappelée par le bouton "Réessayer".
  Future<void> _loadRegions() async {
    final repository = context.read<AuthRepository>();
    setState(() {
      _loadingRegions = true;
      _regionsError = null;
    });
    try {
      final regions = await repository.getRegions();
      if (!mounted) return;
      setState(() {
        _regions = regions;
        _loadingRegions = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _regionsError = e.message;
        _loadingRegions = false;
      });
    }
  }

  /// Efface l'erreur du serveur d'un champ dès que l'utilisateur le modifie.
  void _clearError(String field) {
    if (_errors.containsKey(field)) {
      setState(() => _errors.remove(field));
    }
  }

  /// Range chaque erreur de validation de Laravel sous le bon champ.
  void _applyError(ApiException e) {
    if (e.type == ApiErrorType.validation) {
      const fields = [
        'first_name',
        'last_name',
        'phone',
        'email',
        'region_id',
        'password',
      ];
      for (final field in fields) {
        final message = e.fieldError(field);
        if (message != null) _errors[field] = message;
      }
      if (_errors.isNotEmpty) return;
    }
    // Sinon : message général (réseau coupé, trop de tentatives, etc.).
    _generalError = e.message;
  }

  Future<void> _submit() async {
    // 1) Valider les champs de texte.
    final formOk = _formKey.currentState!.validate();

    // 2) La région et la case des conditions se vérifient à part.
    final regionMissing = _regionId == null;
    final termsMissing = !_acceptedTerms;
    setState(() {
      if (regionMissing) _errors['region_id'] = 'Choisissez votre région.';
      _termsError = termsMissing
          ? "Vous devez accepter les conditions pour créer un compte."
          : null;
    });
    if (!formOk || regionMissing || termsMissing) return;

    final auth = context.read<AuthProvider>();

    setState(() {
      _loading = true;
      _errors.clear();
      _generalError = null;
    });

    try {
      await auth.register(
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        phone: _phoneController.text.replaceAll(' ', ''),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        passwordConfirmation: _confirmController.text,
        regionId: _regionId!,
      );
      // Compte créé : place à la saisie du code reçu par SMS.
      if (mounted) context.go(AppRouter.verifyOtp);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _applyError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // --- Flèche de retour ---
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    tooltip: 'Retour',
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => context.go(AppRouter.login),
                  ),
                ),

                // --- En-tête : pastille, titre, sous-titre ---
                Center(
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: const BoxDecoration(
                      color: Color(0x1FF26A1B), // orange très clair
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_add_alt_1,
                      size: 36,
                      color: AppColors.navy,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Créer un compte',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Rejoignez MotoSûr dès maintenant',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 24),

                // --- Prénom ---
                TextFormField(
                  controller: _firstNameController,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => _clearError('first_name'),
                  decoration: InputDecoration(
                    labelText: 'Prénom',
                    prefixIcon: const Icon(Icons.person_outline),
                    errorText: _errors['first_name'],
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Entrez votre prénom.'
                      : null,
                ),
                const SizedBox(height: 16),

                // --- Nom ---
                TextFormField(
                  controller: _lastNameController,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => _clearError('last_name'),
                  decoration: InputDecoration(
                    labelText: 'Nom',
                    prefixIcon: const Icon(Icons.person_outline),
                    errorText: _errors['last_name'],
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Entrez votre nom.'
                      : null,
                ),
                const SizedBox(height: 16),

                // --- Téléphone ---
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
                  ],
                  onChanged: (_) => _clearError('phone'),
                  decoration: InputDecoration(
                    labelText: 'Téléphone',
                    hintText: '6 XX XX XX XX',
                    prefixIcon: const Icon(Icons.phone_outlined),
                    prefixText: '+237 ',
                    errorText: _errors['phone'],
                  ),
                  validator: (v) {
                    final digits = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                    if (digits.length < 8) {
                      return 'Entrez un numéro valide (8 chiffres minimum).';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // --- E-mail (obligatoire) ---
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => _clearError('email'),
                  decoration: InputDecoration(
                    labelText: 'E-mail',
                    prefixIcon: const Icon(Icons.email_outlined),
                    errorText: _errors['email'],
                  ),
                  validator: (v) {
                    final email = (v ?? '').trim();
                    if (email.isEmpty) return 'Entrez votre adresse e-mail.';
                    final valid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
                    return valid.hasMatch(email)
                        ? null
                        : 'Entrez une adresse e-mail valide.';
                  },
                ),
                const SizedBox(height: 16),

                // --- Région : trois états (chargement, erreur, liste) ---
                _buildRegionField(),
                const SizedBox(height: 16),

                // --- Mot de passe ---
                TextFormField(
                  controller: _passwordController,
                  obscureText: _hidePassword,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => _clearError('password'),
                  decoration: InputDecoration(
                    labelText: 'Mot de passe',
                    helperText: '8 caractères minimum',
                    prefixIcon: const Icon(Icons.lock_outline),
                    errorText: _errors['password'],
                    suffixIcon: IconButton(
                      tooltip: _hidePassword ? 'Afficher' : 'Masquer',
                      icon: Icon(
                        _hidePassword ? Icons.visibility : Icons.visibility_off,
                      ),
                      onPressed: () =>
                          setState(() => _hidePassword = !_hidePassword),
                    ),
                  ),
                  validator: (v) => (v == null || v.length < 8)
                      ? 'Le mot de passe doit contenir au moins 8 caractères.'
                      : null,
                ),
                const SizedBox(height: 16),

                // --- Confirmation du mot de passe ---
                TextFormField(
                  controller: _confirmController,
                  obscureText: _hidePassword,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Confirmer le mot de passe',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  validator: (v) => v != _passwordController.text
                      ? 'Les mots de passe ne correspondent pas.'
                      : null,
                ),
                const SizedBox(height: 12),

                // --- Case des conditions (obligatoire) ---
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      value: _acceptedTerms,
                      onChanged: (value) => setState(() {
                        _acceptedTerms = value ?? false;
                        if (_acceptedTerms) _termsError = null;
                      }),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12),
                        // Toucher le texte coche aussi la case.
                        child: GestureDetector(
                          onTap: () => setState(() {
                            _acceptedTerms = !_acceptedTerms;
                            if (_acceptedTerms) _termsError = null;
                          }),
                          child: const Text(
                            "J'accepte les conditions d'utilisation et la "
                            'politique de confidentialité',
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_termsError != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 12, bottom: 4),
                    child: Text(
                      _termsError!,
                      style: const TextStyle(
                        color: AppColors.sosRed,
                        fontSize: 12,
                      ),
                    ),
                  ),
                const SizedBox(height: 12),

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
                      : const Text("S'inscrire"),
                ),
                const SizedBox(height: 16),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Déjà un compte ?'),
                    TextButton(
                      onPressed: () => context.go(AppRouter.login),
                      child: const Text('Se connecter'),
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

  /// Le champ "Région" selon l'état du chargement.
  Widget _buildRegionField() {
    // 1) Chargement en cours.
    if (_loadingRegions) {
      return const Row(
        children: [
          SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          SizedBox(width: 12),
          Text('Chargement des régions…'),
        ],
      );
    }

    // 2) Échec : on dit pourquoi et on propose de réessayer.
    if (_regionsError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Impossible de charger les régions. $_regionsError',
            style: const TextStyle(color: AppColors.sosRed),
          ),
          TextButton(
            onPressed: _loadRegions,
            child: const Text('Réessayer'),
          ),
        ],
      );
    }

    // 3) Liste déroulante.
    return DropdownButtonFormField<int>(
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Région',
        prefixIcon: const Icon(Icons.location_on_outlined),
        errorText: _errors['region_id'],
      ),
      hint: const Text('Choisissez votre région'),
      items: [
        for (final region in _regions)
          DropdownMenuItem<int>(value: region.id, child: Text(region.name)),
      ],
      onChanged: (value) => setState(() {
        _regionId = value;
        _errors.remove('region_id');
      }),
    );
  }
}