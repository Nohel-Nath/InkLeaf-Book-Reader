import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/shared/widget/success/success_view.dart';
import 'package:inkleaf/app/routes/app_routes.dart';

class PasswordUpdatedScreen extends StatefulWidget {
  const PasswordUpdatedScreen({super.key});

  @override
  State<PasswordUpdatedScreen> createState() => _PasswordUpdatedScreenState();
}

class _PasswordUpdatedScreenState extends ScreenState<PasswordUpdatedScreen> {
  @override
  Widget build(BuildContext context) {
    return SuccessView(
      title: 'Password updated',
      message:
          'Your new password is saved. Log in with it to continue reading.',
      redirectDestination: 'Log in',
      onCountdownComplete: () => context.goNamed(AppRoutes.login.name),
    );
  }
}
