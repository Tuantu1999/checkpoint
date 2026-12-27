import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/authentication/presentation/forgot_password_screen.dart';
import '../../features/authentication/presentation/login_screen.dart';
import '../../features/authentication/presentation/onboarding_screen.dart';
import '../../features/authentication/presentation/register_screen.dart';
import '../../features/authentication/presentation/splash_screen.dart';
import '../../features/calendar/presentation/calendar_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/insights/presentation/insights_screen.dart';
import '../../features/monthly_lock/presentation/monthly_review_screen.dart';
import '../../features/salary/presentation/salary_breakdown_screen.dart';
import '../../features/salary/presentation/salary_config_screen.dart';
import '../../features/salary/presentation/salary_screen.dart';
import '../../features/salary_simulator/presentation/salary_simulator_screen.dart';
import '../../features/settings/presentation/office_location_screen.dart';
import '../../features/settings/presentation/profile_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../providers.dart';
import 'app_shell.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

class _RouterNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = _RouterNotifier();
  ref.listen(authStateProvider, (_, __) => notifier.notify());

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: notifier,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      final loc = state.matchedLocation;
      final isAuthRoute = loc == '/login' || loc == '/register' || loc == '/forgot-password' || loc == '/onboarding';
      final isSplash = loc == '/splash';

      return auth.when(
        data: (user) {
          if (isSplash) return user == null ? '/login' : '/app/home';
          if (user == null && !isAuthRoute) return '/login';
          if (user != null && isAuthRoute) return '/app/home';
          return null;
        },
        loading: () => null, // stay on splash while loading
        error: (_, __) => isSplash ? '/login' : (isAuthRoute ? null : '/login'),
      );
    },
    routes: [
      GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (context, state) => const OnboardingScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
      GoRoute(path: '/forgot-password', builder: (context, state) => const ForgotPasswordScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/app/home', builder: (context, state) => const DashboardScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/app/calendar', builder: (context, state) => const CalendarScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/app/salary',
              builder: (context, state) => const SalaryScreen(),
              routes: [
                GoRoute(path: 'simulator', parentNavigatorKey: _rootNavigatorKey, builder: (context, state) => const SalarySimulatorScreen()),
                GoRoute(path: 'breakdown', parentNavigatorKey: _rootNavigatorKey, builder: (context, state) => const SalaryBreakdownScreen()),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/app/insights', builder: (context, state) => const InsightsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/app/settings',
              builder: (context, state) => const SettingsScreen(),
              routes: [
                GoRoute(path: 'profile', parentNavigatorKey: _rootNavigatorKey, builder: (context, state) => const ProfileScreen()),
                GoRoute(path: 'salary-config', parentNavigatorKey: _rootNavigatorKey, builder: (context, state) => const SalaryConfigScreen()),
                GoRoute(path: 'office-location', parentNavigatorKey: _rootNavigatorKey, builder: (context, state) => const OfficeLocationScreen()),
              ],
            ),
          ]),
        ],
      ),
      GoRoute(
        path: '/app/monthly-review/:ym',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final ym = state.pathParameters['ym'] ?? '';
          final parts = ym.split('-');
          final year = parts.isNotEmpty ? int.tryParse(parts[0]) ?? DateTime.now().year : DateTime.now().year;
          final month = parts.length > 1 ? int.tryParse(parts[1]) ?? DateTime.now().month : DateTime.now().month;
          return MonthlyReviewScreen(year: year, month: month);
        },
      ),
    ],
  );
});
