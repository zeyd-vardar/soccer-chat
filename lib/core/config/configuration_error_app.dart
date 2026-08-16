import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class ConfigurationErrorApp extends StatelessWidget {
  const ConfigurationErrorApp({required this.errors, super.key});

  final List<String> errors;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.settings_outlined, size: 40),
                        const SizedBox(height: 16),
                        Text(
                          'Supabase yapılandırması gerekli',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Uygulamayı başlatmak için proje kökündeki .env '
                          'dosyasını tamamlayın:',
                        ),
                        const SizedBox(height: 12),
                        for (final error in errors)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text('• $error'),
                          ),
                        const SizedBox(height: 10),
                        const Text(
                          'Değerler güvenlik nedeniyle ekranda veya konsolda '
                          'gösterilmez.',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
