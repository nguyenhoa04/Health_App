import 'package:flutter/material.dart';

import 'package:ui_healthapp/core/router/app_routes.dart';
import 'package:ui_healthapp/features/auth/auth_dependencies.dart';
import 'package:ui_healthapp/features/auth/domain/usecases/get_cached_user_usecase.dart';
import 'package:ui_healthapp/features/health/data/health_record_storage.dart';
import 'package:ui_healthapp/features/auth/presentation/widgets/splash_widgets.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late final GetCachedUserUseCase _getCachedUserUseCase;

  @override
  void initState() {
    super.initState();
    _getCachedUserUseCase = GetCachedUserUseCase(
      AuthDependencies.buildRepository(),
    );
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await Future.delayed(const Duration(seconds: 2));
    try {
      final user = await _getCachedUserUseCase();
      if (user != null) {
        await HealthRecordStorage().initialize(userId: user.id);
      } else {
        HealthRecordStorage().clear();
      }
      if (!mounted) return;
      final targetRoute = user != null ? AppRoutes.home : AppRoutes.onboarding;
      Navigator.pushReplacementNamed(context, targetRoute);
    } catch (_) {
      HealthRecordStorage().clear();
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, AppRoutes.onboarding);
    }
  }

  @override
  Widget build(BuildContext context) {
    return const SplashView();
  }
}
