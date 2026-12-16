import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:motosur/core/network/api_exception.dart';
import 'package:motosur/core/theme/app_theme.dart';
import 'package:motosur/features/auth/data/auth_repository.dart';
import 'package:motosur/features/auth/models/region_model.dart';
import 'package:motosur/features/auth/providers/auth_provider.dart';

/// Consultation et modification du profil du client.
/// Le numéro de téléphone n'est pas modifiable (l'API ne le permet pas).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _emailController;
  late final String _phone;

  List<RegionModel> _regions = [];
  bool _loadingRegions = true;
  String? _regionsError;
  int? _regionId;

  bool _saving = false;
  final Map<String, String> _errors = {};
  String? _generalError;

  @override
  void initState() {
    super.initState();
    // On remplit le formulaire avec les informations actuelles.
    final user = context.read<AuthProvider>().user!;
    _firstNameController = TextEditingController(text: user.firstName);
    _lastNameController = TextEditingController(text: user.lastName);
    _emailController = TextEditingController(text: user.email ?? '');
    _phone = user.phone;
    _regionId = user.region?.id;
    _loadRegions();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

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

  void _clearError(String field) {
    if (_errors.containsKey(field)) setState(() => _errors.remove(field));
  }

  void _applyError(ApiException e) {
    if (e.type == ApiErrorType.validation) {
      for (final field in ['first_name', 'last_name', 'email', 'region_id']) {
        final message = e.fieldError(field);
        if (message != null) _errors[field] = message;
      }
      if (_errors.isNotEmpty) return;
    }
    _generalError = e.message;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    setState(() {
      _saving = true;
      _errors.clear();
      _generalError = null;
    });

    try {
      await auth.updateProfile(
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        email: _emailController.text.trim(),
        regionId: _regionId,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil mis à jour.')),
      );
      context.pop(); // retour aux paramètres
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _applyError(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mon profil')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Prénom
                TextFormField(
                  controller: _firstNameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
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

                // Nom
                TextFormField(
                  controller: _lastNameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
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

                // Téléphone : lecture seule
                TextFormField(
                  initialValue: _phone,
                  enabled: false,
                  decoration: const InputDecoration(
                    labelText: 'Téléphone',
                    prefixIcon: Icon(Icons.phone_outlined),
                    helperText: 'Le numéro ne peut pas être modifié.',
                  ),
                ),
                const SizedBox(height: 16),

                // E-mail
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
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

                _buildRegionField(),
                const SizedBox(height: 24),

                if (_generalError != null) ...[
                  Text(
                    _generalError!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.sosRed),
                  ),
                  const SizedBox(height: 12),
                ],

                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Enregistrer'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRegionField() {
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

    if (_regionsError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Impossible de charger les régions. $_regionsError',
            style: const TextStyle(color: AppColors.sosRed),
          ),
          TextButton(onPressed: _loadRegions, child: const Text('Réessayer')),
        ],
      );
    }

    return DropdownButtonFormField<int>(
      isExpanded: true,
      initialValue: _regionId, // la région actuelle est présélectionnée
      decoration: InputDecoration(
        labelText: 'Région',
        prefixIcon: const Icon(Icons.location_on_outlined),
        errorText: _errors['region_id'],
      ),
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