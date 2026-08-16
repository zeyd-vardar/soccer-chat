import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';

class MainBottomNavigation extends StatelessWidget {
  const MainBottomNavigation({required this.selectedIndex, super.key});

  final int selectedIndex;

  @override
  Widget build(BuildContext context) => NavigationBar(
    selectedIndex: selectedIndex,
    onDestinationSelected: (index) {
      if (index == selectedIndex) return;
      switch (index) {
        case 0:
          context.goNamed(AppRoute.home.name);
        case 1:
          context.goNamed(AppRoute.myTeam.name);
        case 2:
          context.goNamed(AppRoute.profile.name);
      }
    },
    destinations: const [
      NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Anasayfa'),
      NavigationDestination(
        icon: Icon(Icons.shield_outlined),
        label: 'Takımım',
      ),
      NavigationDestination(
        icon: Icon(Icons.person_outline),
        label: 'Profilim',
      ),
    ],
  );
}
