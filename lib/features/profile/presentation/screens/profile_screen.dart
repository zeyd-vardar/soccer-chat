import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/domain/models/app_user.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../notifications/presentation/providers/notification_providers.dart';
import '../../../home/presentation/widgets/main_bottom_navigation.dart';
import '../../../../core/session/session_providers.dart';
import '../../../../shared/widgets/auth_required_panel.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(appSessionProvider).isGuest) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profil')),
        body: const Center(
          child: AuthRequiredPanel(
            message:
                'Misafir Kullanıcı\n\nUygulamayı misafir olarak kullanıyorsunuz. Hesap oluşturarak sohbete katılabilir, takımınızı seçebilir ve maç bildirimlerini açabilirsiniz.',
          ),
        ),
        bottomNavigationBar: const MainBottomNavigation(selectedIndex: 2),
      );
    }
    final authState = ref.watch(authStateProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: authState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) =>
            const Center(child: Text('Profil bilgileri yüklenemedi.')),
        data: (user) => user == null
            ? const Center(child: Text('Profil için giriş yapmalısınız.'))
            : _ProfileContent(user: user),
      ),
      bottomNavigationBar: const MainBottomNavigation(selectedIndex: 2),
    );
  }
}

class _ProfileContent extends ConsumerWidget {
  const _ProfileContent({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loading = ref.watch(authControllerProvider).isLoading;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        CircleAvatar(
          radius: 42,
          backgroundImage: user.avatarUrl == null
              ? null
              : NetworkImage(user.avatarUrl!),
          child: user.avatarUrl == null
              ? const Icon(Icons.person, size: 42)
              : null,
        ),
        const SizedBox(height: 12),
        Text(
          user.displayName,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        Text('@${user.username}', textAlign: TextAlign.center),
        const SizedBox(height: 24),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.alternate_email),
                title: const Text('Kullanıcı adı'),
                subtitle: Text(user.username),
              ),
              ListTile(
                leading: const Icon(Icons.badge_outlined),
                title: const Text('Görünen ad'),
                subtitle: Text(user.displayName),
              ),
              ListTile(
                leading: const Icon(Icons.email_outlined),
                title: const Text('E-posta'),
                subtitle: Text(user.email ?? 'E-posta bilgisi yok'),
              ),
              const ListTile(
                leading: Icon(Icons.shield_outlined),
                title: Text('Üyelik türü'),
                subtitle: Text('Ücretsiz'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: loading
              ? null
              : () async {
                  await ref
                      .read(notificationCoordinatorProvider)
                      .unregisterCurrentDevice();
                  await ref.read(authControllerProvider.notifier).signOut();
                },
          icon: const Icon(Icons.logout),
          label: const Text('Çıkış yap'),
        ),
      ],
    );
  }
}
