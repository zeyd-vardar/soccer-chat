import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/session/session_providers.dart';
import '../../../../shared/widgets/app_logo.dart';
import '../../domain/auth_form_validator.dart';
import '../providers/auth_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showError(Object error) {
    final message = error is AppException ? error.message : 'Bir hata oluştu.';
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _emailLogin() async {
    if (!_formKey.currentState!.validate()) return;
    await ref
        .read(authControllerProvider.notifier)
        .signInWithEmail(_emailController.text, _passwordController.text);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authControllerProvider, (previous, next) {
      next.whenOrNull(error: (error, stackTrace) => _showError(error));
    });
    final isLoading = ref.watch(authControllerProvider).isLoading;

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 20),
              const Align(child: AppLogo()),
              const SizedBox(height: 28),
              Text(
                'Tekrar hoş geldin',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              const Text('Maç odalarına katılmak için giriş yap.'),
              const SizedBox(height: 24),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(labelText: 'E-posta'),
                validator: AuthFormValidator.email,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                decoration: const InputDecoration(labelText: 'Şifre'),
                validator: (value) =>
                    value == null || value.isEmpty ? 'Şifrenizi girin.' : null,
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: isLoading ? null : _emailLogin,
                child: isLoading
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('E-posta ile giriş yap'),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Row(
                  children: [
                    Expanded(child: Divider()),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text('veya'),
                    ),
                    Expanded(child: Divider()),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: isLoading || !AppConfig.googleAuthEnabled
                    ? null
                    : () => ref
                          .read(authControllerProvider.notifier)
                          .signInWithGoogle(),
                icon: const Icon(Icons.g_mobiledata),
                label: const Text('Google ile devam et'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: isLoading || !AppConfig.appleAuthEnabled
                    ? null
                    : () => ref
                          .read(authControllerProvider.notifier)
                          .signInWithApple(),
                icon: const Icon(Icons.apple),
                label: const Text('Apple ile devam et'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: isLoading || !AppConfig.phoneAuthEnabled
                    ? null
                    : () => context.pushNamed(AppRoute.phoneAuth.name),
                icon: const Icon(Icons.phone_outlined),
                label: const Text('Telefon numarası ile devam et'),
              ),
              if (AppConfig.guestModeEnabled) ...[
                const SizedBox(height: 10),
                TextButton.icon(
                  key: const Key('continue-as-guest'),
                  onPressed: isLoading
                      ? null
                      : () => ref.read(guestSessionProvider).continueAsGuest(),
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text('Misafir Olarak Devam Et'),
                ),
              ],
              TextButton(
                onPressed: isLoading
                    ? null
                    : () => context.pushNamed(AppRoute.register.name),
                child: const Text('Hesabın yok mu? Kayıt ol'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
