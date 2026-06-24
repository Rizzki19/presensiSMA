import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'package:presen_app/core/enums/gender.dart';
import 'package:presen_app/features/attendance/presentation/screens/attendance_screen.dart';
import 'package:presen_app/features/attendance/presentation/screens/check_in_screen.dart';
import 'package:presen_app/features/attendance/presentation/screens/checkout_screen.dart';
import 'package:presen_app/features/attendance/presentation/screens/full_map_screen.dart';
import 'package:presen_app/features/auth/presentation/screens/signin_screen.dart';
import 'package:presen_app/features/auth/presentation/screens/signup_screen.dart';
import 'package:presen_app/features/history/presentation/screens/history_screen.dart';
import 'package:presen_app/features/profile/domain/entities/profile.dart';
import 'package:presen_app/features/profile/presentation/screens/profile_screen.dart';
import 'package:presen_app/features/profile/presentation/screens/student_list_screen.dart';
import 'package:presen_app/features/splash/splash_screen.dart';
import 'package:presen_app/main_wrapper.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

class AppRoute {
  static const String splashScreen = 'splash';
  static const String signinScreen = 'signin';
  static const String signupScreen = 'signup';
  static const String historyScreen = 'history';
  static const String attendanceScreen = 'attendance';
  static const String fullMapScreen = 'fullMap';
  static const String profileScreen = 'profile';
  static const String checkinScreen = 'checkin';
  static const String checkoutScreen = 'checkout';

  static final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    routes: [
      GoRoute(
        name: splashScreen,
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        name: signinScreen,
        path: '/signin',
        pageBuilder: (context, state) {
          return _fadePage(state: state, child: const SignInScreen());
        },
      ),

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        name: signupScreen,
        path: '/signup',
        pageBuilder: (context, state) {
          return _fadePage(state: state, child: const SignUpScreen());
        },
      ),

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        name: checkinScreen,
        path: '/checkin',
        pageBuilder: (context, state) {
          return _fadePage(state: state, child: const CheckInScreen());
        },
      ),

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        name: checkoutScreen,
        path: '/checkout',
        pageBuilder: (context, state) {
          return _fadePage(state: state, child: const CheckoutScreen());
        },
      ),

      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainWrapper(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: attendanceScreen,
                path: '/attendance',
                builder: (context, state) => const AttendanceScreen(),
              ),
            ],
          ),

          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/presensi',
                builder: (context, state) => const CheckInScreen(),
              ),
            ],
          ),

          StatefulShellBranch(
            routes: [
              GoRoute(
                name: historyScreen,
                path: '/history',
                builder: (context, state) => const HistoryScreen(),
              ),
            ],
          ),

          StatefulShellBranch(
            routes: [
              GoRoute(
                name: profileScreen,
                path: '/profile',
                builder: (context, state) {
                  final profile = state.extra is Profile
                      ? state.extra as Profile
                      : null;

                  return ProfileScreen(
                    profile:
                        profile ??
                        const Profile(
                          id: 1,
                          name: 'Rizki Romadhoni',
                          email: 'rizki@gmail.com',
                          password: '',
                          position: 'Siswa',
                          gender: Gender.male,
                        ),
                  );
                },
              ),
            ],
          ),
        ],
      ),

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        name: fullMapScreen,
        path: '/full-map',
        pageBuilder: (context, state) {
          final data = state.extra;

          if (data is! Map<String, dynamic>) {
            return const MaterialPage(
              child: Scaffold(
                body: Center(child: Text('Data maps tidak ditemukan')),
              ),
            );
          }

          final initialLocation = data['initial_location'] as Position;
          final markers = data['markers'] as Set<Marker>;
          final onPressed = data['on_pressed'] as VoidCallback;

          return _fadePage(
            state: state,
            child: FullMapScreen(
              initialLocation: initialLocation,
              markers: markers,
              onPressed: onPressed,
            ),
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/students',
        pageBuilder: (context, state) {
          return _fadePage(state: state, child: const StudentListScreen());
        },
      ),
    ],
  );

  static CustomTransitionPage _fadePage({
    required GoRouterState state,
    required Widget child,
  }) {
    return CustomTransitionPage(
      key: state.pageKey,
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: CurveTween(curve: Curves.easeIn).animate(animation),
          child: child,
        );
      },
    );
  }
}
