import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../providers/providers.dart';
import '../screens/auth_screens.dart';
import '../screens/cases_screen.dart';
import '../screens/chat_screen.dart';
import '../screens/detail_screen.dart';
import '../screens/home_screen.dart';
import '../screens/notifications_screen.dart';
import '../screens/profile_screens.dart';
import '../screens/publish_screen.dart';
import '../screens/search_screen.dart';
import '../components/main_shell.dart';

/// Rutas que necesitan una sesión iniciada.
const _protected = ['/publish', '/cases', '/profile', '/chat', '/edit', '/saved'];

GoRouter buildRouter(AuthProvider auth) => GoRouter(
      initialLocation: '/',
      refreshListenable: auth,
      redirect: (context, state) {
        final path = state.matchedLocation;
        if (!auth.isLoggedIn && _protected.any(path.startsWith)) {
          return '/login?from=${Uri.encodeComponent(state.uri.toString())}';
        }
        return null;
      },
      routes: [
        GoRoute(path: '/', builder: (_, _) => const SplashScreen()),
        GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
        GoRoute(
          path: '/login',
          builder: (_, s) => LoginScreen(
            from: s.uri.queryParameters['from'],
            register: s.uri.queryParameters['tab'] == 'register',
          ),
        ),
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => MainShell(shell: shell),
          branches: [
            StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, _) => const HomeScreen())]),
            StatefulShellBranch(routes: [GoRoute(path: '/publish', builder: (_, _) => const PublishScreen())]),
            StatefulShellBranch(routes: [GoRoute(path: '/cases', builder: (_, _) => const CasesScreen())]),
            StatefulShellBranch(routes: [GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen())]),
          ],
        ),
        GoRoute(
          path: '/search',
          builder: (_, s) => SearchScreen(
            initialQuery: s.uri.queryParameters['q'] ?? '',
            initialCategory: s.uri.queryParameters['cat'],
          ),
        ),
        GoRoute(path: '/item/:id', builder: (_, s) => DetailScreen(itemId: s.pathParameters['id']!)),
        GoRoute(path: '/chat/:id', builder: (_, s) => ChatScreen(itemId: s.pathParameters['id']!)),
        GoRoute(path: '/notifications', builder: (_, _) => const NotificationsScreen()),
        GoRoute(path: '/help', builder: (_, _) => const HelpScreen()),
        GoRoute(path: '/edit/:id', builder: (_, s) => PublishScreen(editId: s.pathParameters['id'])),
        GoRoute(path: '/saved', builder: (_, _) => const SavedScreen()),
      ],
      errorBuilder: (_, _) => const Scaffold(body: Center(child: Text('Página no encontrada'))),
    );
