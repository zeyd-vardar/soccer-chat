import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/routing/app_routes.dart';
import '../../domain/auth_form_validator.dart';
import '../../domain/models/registration_outcome.dart';
import '../../domain/username_validator.dart';
import '../providers/auth_providers.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordConfirmation = TextEditingController();

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _passwordConfirmation.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    final outcome = await ref
        .read(authControllerProvider.notifier)
        .register(
          email: _email.text,
          password: _password.text,
          username: _username.text,
        );
    if (!mounted || outcome == null) return;
    if (outcome == RegistrationOutcome.emailConfirmationRequired) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('E-posta doğrulaması gerekli'),
          content: const Text(
            'Hesabınız oluşturuldu. Giriş yapmadan önce e-posta adresinize '
            'gönderilen doğrulama bağlantısını açın.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Tamam'),
            ),
          ],
        ),
      );
      if (mounted) context.goNamed(AppRoute.login.name);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authControllerProvider, (previous, next) {
      next.whenOrNull(
        error: (error, stackTrace) {
          final message = error is AppException
              ? error.message
              : 'Bir hata oluştu.';
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(message)));
        },
      );
    });
    final loading = ref.watch(authControllerProvider).isLoading;
    return Scaffold(
      appBar: AppBar(title: const Text('Kayıt ol')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'Aramıza katıl',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _username,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newUsername],
              decoration: const InputDecoration(
                labelText: 'Kullanıcı adı',
                helperText: '3–20 karakter; harf, sayı ve underscore',
              ),
              validator: (value) =>
                  UsernameValidator.isValid(value?.trim() ?? '')
                  ? null
                  : 'Geçerli bir kullanıcı adı girin.',
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'E-posta'),
              validator: AuthFormValidator.email,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _password,
              obscureText: true,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              decoration: const InputDecoration(
                labelText: 'Şifre',
                helperText: 'En az 8 karakter; en az bir harf ve bir sayı',
              ),
              validator: AuthFormValidator.password,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _passwordConfirmation,
              obscureText: true,
              autofillHints: const [AutofillHints.newPassword],
              decoration: const InputDecoration(labelText: 'Şifre tekrar'),
              validator: (value) =>
                  AuthFormValidator.passwordConfirmation(value, _password.text),
              onFieldSubmitted: loading ? null : (_) => _register(),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: loading ? null : _register,
              child: loading
                  ? const CircularProgressIndicator()
                  : const Text('Hesap oluştur'),
            ),
          ],
        ),
      ),
    );
  }
}
