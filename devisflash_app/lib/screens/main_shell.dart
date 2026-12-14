import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/auth_service.dart';

class MainShell extends StatelessWidget {
  const MainShell({required this.child, required this.authService, super.key});

  final Widget child;
  final AuthService authService;

  int _selectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    if (location.startsWith('/catalog')) return 1;
    if (location.startsWith('/clients')) return 2;
    return 0;
  }

  String _title(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    if (location.startsWith('/catalog')) return 'Catalogue';
    if (location.startsWith('/clients')) return 'Clients';
    if (location.startsWith('/profile')) return 'Mon entreprise';
    if (location.startsWith('/quotes/new')) return 'Nouveau devis';
    return 'Devis';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(_title(context)),
          actions: [
            IconButton(
              tooltip: 'Mon entreprise',
              onPressed: () => context.push('/profile'),
              icon: const Icon(Icons.person_outline),
            ),
            IconButton(
              tooltip: 'Se déconnecter',
              onPressed: () async {
                await authService.logout();
                if (context.mounted) context.go('/login');
              },
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
        body: child,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex(context),
          onDestinationSelected: (index) {
            switch (index) {
              case 0:
                context.go('/');
              case 1:
                context.go('/catalog');
              case 2:
                context.go('/clients');
            }
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.description_outlined),
              selectedIcon: Icon(Icons.description),
              label: 'Devis',
            ),
            NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2),
              label: 'Catalogue',
            ),
            NavigationDestination(
              icon: Icon(Icons.people_outline),
              selectedIcon: Icon(Icons.people),
              label: 'Clients',
            ),
          ],
        ),
      );
}
