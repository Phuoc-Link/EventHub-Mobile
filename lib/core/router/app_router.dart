import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/events/presentation/screens/event_detail_screen.dart';
import '../../features/events/presentation/screens/explore_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/registrations/presentation/screens/my_registrations_screen.dart';
import '../constants/app_strings.dart';
import 'main_shell.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/splash',
    redirect: (_, route) {
      final status = ref.read(authProvider).status;
      final path = route.uri.path;
      final isPublicForm = path == '/login' || path == '/register';

      return switch (status) {
        AuthStatus.checking ||
        AuthStatus.unavailable => path == '/splash' ? null : '/splash',
        AuthStatus.signedOut => isPublicForm ? null : '/login',
        AuthStatus.authenticated =>
          isPublicForm || path == '/splash' || path == '/' ? '/explore' : null,
      };
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(
        path: '/login',
        builder: (_, route) =>
            LoginScreen(initialEmail: route.uri.queryParameters['email']),
      ),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => MainShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/explore',
                builder: (_, _) => const ExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/registrations',
                builder: (_, _) => const MyRegistrationsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/manage',
                builder: (_, _) =>
                    const _TabPlaceholder(icon: Icons.event_note_outlined),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/events/:eventId',
        builder: (_, route) => EventDetailScreen(
          eventId: int.tryParse(route.pathParameters['eventId'] ?? '') ?? 0,
          initialScheduleId: int.tryParse(
            route.uri.queryParameters['schedule'] ?? '',
          ),
        ),
      ),
    ],
  );

  // Giữ một router để bảo toàn vị trí từng tab khi hồ sơ thay đổi.
  ref.listen(authProvider.select((session) => session.status), (_, _) {
    router.refresh();
  });
  ref.onDispose(router.dispose);

  return router;
});

class _TabPlaceholder extends StatelessWidget {
  const _TabPlaceholder({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: theme.colorScheme.primary),
            const SizedBox(height: 12),
            Text(
              AppStrings.tabComingSoon,
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
