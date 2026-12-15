import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:motosur/core/network/api_exception.dart';
import 'package:motosur/core/theme/app_theme.dart';
import 'package:motosur/features/auth/providers/auth_provider.dart';

/// Écran de saisie du code reçu par SMS (6 chiffres).
///
/// Si le code est bon, Laravel renvoie un jeton : l'utilisateur est
/// connecté et le routeur ouvre l'accueil tout seul.
class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  // Délai avant de pouvoir redemander un code.
  static const int _resendDelay = 30;

  final _codeController = TextEditingController();

  bool _verifying = false; // vrai pendant la vérification du code
  bool _resending = false; // vrai pendant le renvoi d'un code

  String? _error; // sous le champ : code faux, expiré, bloqué
  String? _generalError; // au-dessus du bouton : réseau coupé, etc.

  int _secondsLeft = _resendDelay;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  /// Lance (ou relance) le compte à rebours du bouton "Renvoyer le code".
  void _startCountdown() {
    _timer?.cancel();
    _secondsLeft = _resendDelay;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _secondsLeft--;
        if (_secondsLeft <= 0) timer.cancel();
      });
    });
  }

  Future<void> _verify() async {
    final code = _codeController.text.trim();
    if (code.length != 6) {
      setState(() => _error = 'Entrez les 6 chiffres du code.');
      return;
    }

    final auth = context.read<AuthProvider>();
    setState(() {
      _verifying = true;
      _error = null;
      _generalError = null;
    });

    try {
      // En cas de succès, l'AuthProvider passe en "authenticated" et le
      // routeur ouvre l'accueil : rien d'autre à faire ici.
      await auth.verifyOtp(code);
    } on ApiException catch (e) {
      if (!mounted) return;
      final isCodeProblem = e.errorCode == ApiErrorCode.otpInvalid ||
          e.errorCode == ApiErrorCode.otpExpired ||
          e.errorCode == ApiErrorCode.otpLocked;
      setState(() {
        if (isCodeProblem) {
          _error = e.message; // sous le champ du code
        } else {
          _generalError = e.message; // au-dessus du bouton
        }
      });
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _resend() async {
    final auth = context.read<AuthProvider>();
    setState(() {
      _resending = true;
      _error = null;
      _generalError = null;
    });

    try {
      await auth.resendOtp();
      if (!mounted) return;
      _codeController.clear();
      _startCountdown();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Un nouveau code a été envoyé.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _generalError = e.message);
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // watch : l'écran se redessine quand le provider change.
    final auth = context.watch<AuthProvider>();
    final phone = auth.pendingPhone ?? '';
    // Non nul seulement en développement (SMS simulé par Laravel).
    final debugOtp = auth.debugOtp;

    final canResend = _secondsLeft <= 0 && !_resending && !_verifying;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Flèche de retour : on abandonne la vérification, et le routeur
              // renvoie tout seul vers la connexion.
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  tooltip: 'Retour',
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => auth.cancelVerification(),
                ),
              ),
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: const BoxDecoration(
                    color: Color(0x1FF26A1B),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.sms_outlined,
                    size: 36,
                    color: AppColors.navy,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Vérification du numéro',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                'Un code à 6 chiffres a été envoyé par SMS au $phone.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 24),

              // --- Mode développement : le SMS est simulé ---
              if (debugOtp != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Mode test : code simulé $debugOtp',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _codeController.text = debugOtp,
                        child: const Text('Remplir'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // --- Le champ du code ---
              TextField(
                controller: _codeController,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                maxLength: 6,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 12,
                ),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                decoration: InputDecoration(
                  counterText: '', // cache le compteur "0/6"
                  hintText: '······',
                  errorText: _error,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Le code est valable 5 minutes.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 24),

              // Erreur générale : juste au-dessus du bouton.
              if (_generalError != null) ...[
                Text(
                  _generalError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.sosRed),
                ),
                const SizedBox(height: 12),
              ],

              FilledButton(
                onPressed: _verifying ? null : _verify,
                child: _verifying
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Vérifier'),
              ),
              const SizedBox(height: 12),

              // --- Renvoyer le code (après le compte à rebours) ---
              OutlinedButton(
                onPressed: canResend ? _resend : null,
                child: Text(
                  _secondsLeft > 0
                      ? 'Renvoyer le code dans $_secondsLeft s'
                      : 'Renvoyer le code',
                ),
              ),
              const SizedBox(height: 8),

              TextButton(
                onPressed: () => auth.cancelVerification(),
                child: const Text('Retour à la connexion'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}