import 'package:flutter/material.dart';

import 'package:ui_healthapp/core/router/app_routes.dart';
import 'package:ui_healthapp/features/auth/presentation/widgets/onboarding_widgets.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return OnboardingContent(
      onLoginTap: () => Navigator.pushNamed(context, AppRoutes.signIn),
      onSignUpTap: () => Navigator.pushNamed(context, AppRoutes.signUp),
    );
  }
}
