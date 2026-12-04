import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/events/presentation/screens/event_detail_screen.dart';
import '../../features/events/presentation/screens/event_form_screen.dart';
import '../../features/events/presentation/screens/explore_screen.dart';
import '../../features/events/presentation/screens/my_events_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/profile/presentation/screens/edit_profile_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/registrations/presentation/screens/my_registrations_screen.dart';
import '../../features/registrations/presentation/screens/schedule_participants_screen.dart';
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
                builder: (_, _) => const MyEventsScreen(),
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
        path: '/notifications',
        builder: (_, _) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/profile/edit',
        builder: (_, _) => const EditProfileScreen(),
      ),
      GoRoute(path: '/events/new', builder: (_, _) => const EventFormScreen()),
      GoRoute(
        path: '/events/:eventId/edit',
        builder: (_, route) => EventFormScreen(
          eventId: int.tryParse(route.pathParameters['eventId'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: '/events/:eventId/schedules/:scheduleId/participants',
        builder: (_, route) => ScheduleParticipantsScreen(
          eventId: int.tryParse(route.pathParameters['eventId'] ?? '') ?? 0,
          scheduleId:
              int.tryParse(route.pathParameters['scheduleId'] ?? '') ?? 0,
        ),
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
