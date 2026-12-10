import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/dialogs.dart';
import '../../navigation/app_routes.dart';
import '../../services/app_session.dart';
import '../../services/auth_service.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/auth_layout.dart';
import '../../widgets/primary_button.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    try {
      await AuthService.register(
        fullName: _name.text.trim(),
        email: _email.text.trim(),
        phone: _phone.text.trim(),
        password: _password.text.trim(),
      );
      await AppSession.start();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nalog je uspešno kreiran.')),
      );
      Navigator.pushNamedAndRemoveUntil(context, AppRoutes.shell, (_) => false);
    } catch (e) {
      if (!mounted) return;
      await showErrorDialog(context, AuthService.friendlyError(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      eyebrow: 'NOVI NALOG',
      title: 'Kreiraj nalog',
      subtitle: 'Unesi podatke i pronađi svog majstora.',
      footer: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Već imaš nalog?',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Prijavi se',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.secondary,
              ),
            ),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            AppTextField(
              label: 'Ime i prezime',
              hint: 'Ana Jovanović',
              controller: _name,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Unesi ime i prezime'
                  : null,
            ),
            const SizedBox(height: 17),
            AppTextField(
              label: 'E-mail adresa',
              hint: 'ana@email.com',
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              validator: (v) => (v == null || !v.contains('@'))
                  ? 'Unesi ispravan e-mail'
                  : null,
            ),
            const SizedBox(height: 17),
            AppTextField(
              label: 'Broj telefona',
              hint: '+381 64 123 4567',
              controller: _phone,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 17),
            AppTextField(
              label: 'Lozinka',
              hint: 'Najmanje 8 karaktera',
              controller: _password,
              obscure: true,
              validator: (v) => (v == null || v.length < 8)
                  ? 'Lozinka mora imati najmanje 8 karaktera'
                  : null,
            ),
            const SizedBox(height: 25),
            PrimaryButton(
              label: _isLoading ? 'Kreiranje naloga...' : 'Kreiraj nalog',
              icon: _isLoading ? null : Icons.arrow_forward,
              onPressed: _isLoading ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
