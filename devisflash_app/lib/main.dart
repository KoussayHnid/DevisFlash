import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'screens/catalog_screen.dart';
import 'screens/clients_screen.dart';
import 'screens/create_quote_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/main_shell.dart';
import 'screens/profile_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'services/api_service.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final authService = AuthService();
  await authService.initialize();
  final api = ApiService(authService: authService);
  final router = GoRouter(
    initialLocation: authService.isAuthenticated ? '/' : '/login',
    refreshListenable: authService,
    redirect: (context, state) {
      final isAuthRoute = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';
      if (!authService.isAuthenticated && !isAuthRoute) return '/login';
      if (authService.isAuthenticated && isAuthRoute) return '/';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => LoginScreen(authService: authService),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => RegisterScreen(authService: authService),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            MainShell(authService: authService, child: child),
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => DashboardScreen(api: api),
          ),
          GoRoute(
            path: '/quotes/new',
            builder: (context, state) => CreateQuoteScreen(
              api: api,
              initialClientId: state.extra as int?,
            ),
          ),
          GoRoute(
            path: '/catalog',
            builder: (context, state) => CatalogScreen(api: api),
          ),
          GoRoute(
            path: '/clients',
            builder: (context, state) => ClientsScreen(api: api),
          ),
          GoRoute(
            path: '/profile',
            builder: (context, state) =>
                ProfileScreen(api: api, authService: authService),
          ),
        ],
      ),
    ],
  );

  runApp(DevisFlashApp(router: router));
}

class DevisFlashApp extends StatelessWidget {
  const DevisFlashApp({required this.router, super.key});

  final GoRouter router;

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'DevisFlash',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: router,
      );
}
