import 'package:flutter/material.dart';

import 'app_routes.dart';
import 'package:ui_healthapp/features/auth/presentation/pages/onboarding_screen.dart';
import 'package:ui_healthapp/features/auth/presentation/pages/sign_in_screen.dart';
import 'package:ui_healthapp/features/auth/presentation/pages/sign_up_screen.dart';
import 'package:ui_healthapp/features/auth/presentation/pages/splash_screen.dart';
import 'package:ui_healthapp/features/home/presentation/pages/home_screen.dart';

class AppRouter {
  static final Map<String, WidgetBuilder> _routes = {
    AppRoutes.splash: (_) => const SplashScreen(),
    AppRoutes.onboarding: (_) => const OnboardingScreen(),
    AppRoutes.signIn: (_) => const SignInScreen(),
    AppRoutes.signUp: (_) => const SignUpScreen(),
    AppRoutes.home: (_) => const HomeScreen(),
  };

  static String get initialRoute => AppRoutes.splash;

  static Map<String, WidgetBuilder> get routes => Map.unmodifiable(_routes);

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final builder = _routes[settings.name];
    if (builder != null) {
      return MaterialPageRoute(
        builder: builder,
        settings: settings,
      );
    }

    // Fallback to splash screen when the requested route is unknown.
    return MaterialPageRoute(
      builder: (_) => const SplashScreen(),
      settings: settings,
    );
  }
}
