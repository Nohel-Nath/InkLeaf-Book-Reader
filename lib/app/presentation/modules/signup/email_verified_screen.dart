import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/shared/widget/success/success_view.dart';
import 'package:inkleaf/app/routes/app_routes.dart';

class EmailVerifiedScreen extends StatefulWidget {
  const EmailVerifiedScreen({super.key});

  @override
  State<EmailVerifiedScreen> createState() => _EmailVerifiedScreenState();
}

class _EmailVerifiedScreenState extends ScreenState<EmailVerifiedScreen> {
  @override
  Widget build(BuildContext context) {
    return SuccessView(
      title: 'Email verified',
      message:
          'Your account is ready. Upload your first book and start reading.',
      redirectDestination: 'Home',
      onCountdownComplete: () => context.goNamed(AppRoutes.home.name),
    );
  }
}
