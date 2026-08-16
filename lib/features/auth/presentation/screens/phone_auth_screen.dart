import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../providers/auth_providers.dart';

class PhoneAuthScreen extends ConsumerStatefulWidget {
  const PhoneAuthScreen({super.key});

  @override
  ConsumerState<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends ConsumerState<PhoneAuthScreen> {
  final _phone = TextEditingController(text: '+90');
  final _otp = TextEditingController();
  bool _codeSent = false;

  @override
  void dispose() {
    _phone.dispose();
    _otp.dispose();
    super.dispose();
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
      appBar: AppBar(title: const Text('Telefon ile giriş')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text('Telefon numaranızı ülke koduyla birlikte girin.'),
          const SizedBox(height: 20),
          TextField(
            controller: _phone,
            enabled: !_codeSent,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Telefon numarası'),
          ),
          if (_codeSent) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _otp,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              decoration: const InputDecoration(labelText: 'Doğrulama kodu'),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: loading
                ? null
                : () async {
                    if (_codeSent) {
                      await ref
                          .read(authControllerProvider.notifier)
                          .verifyPhoneOtp(_phone.text, _otp.text);
                    } else {
                      final sent = await ref
                          .read(authControllerProvider.notifier)
                          .sendPhoneOtp(_phone.text);
                      if (sent && mounted) setState(() => _codeSent = true);
                    }
                  },
            child: loading
                ? const CircularProgressIndicator()
                : Text(_codeSent ? 'Kodu doğrula' : 'Kod gönder'),
          ),
        ],
      ),
    );
  }
}
