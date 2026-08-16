import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/app_routes.dart';

class AuthRequiredPanel extends StatelessWidget {
  const AuthRequiredPanel({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.lock_outline, size: 42),
        const SizedBox(height: 12),
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            OutlinedButton(
              onPressed: () => context.pushNamed(AppRoute.login.name),
              child: const Text('Giriş Yap'),
            ),
            const SizedBox(width: 10),
            FilledButton(
              onPressed: () => context.pushNamed(AppRoute.register.name),
              child: const Text('Kayıt Ol'),
            ),
          ],
        ),
      ],
    ),
  );
}
