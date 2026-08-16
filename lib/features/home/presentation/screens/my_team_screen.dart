import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/session/session_providers.dart';
import '../../../../shared/widgets/auth_required_panel.dart';
import '../widgets/main_bottom_navigation.dart';

class MyTeamScreen extends ConsumerWidget {
  const MyTeamScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Takımım')),
    body: Center(
      child: ref.watch(appSessionProvider).isGuest
          ? const AuthRequiredPanel(
              message: 'Takımını seçmek için hesap oluşturmalısın.',
            )
          : const Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.shield_outlined, size: 52),
                  SizedBox(height: 14),
                  Text('Takım özelliği yakında.'),
                  SizedBox(height: 6),
                  Text(
                    'Favori takımınız ileride profilinizdeki seçimle burada gösterilecek.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
    ),
    bottomNavigationBar: const MainBottomNavigation(selectedIndex: 1),
  );
}
