import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/shared/widget/success/success_view.dart';
import 'package:inkleaf/app/routes/app_routes.dart';

/// Shown once an account has been deleted. After the countdown it opens Sign
/// up, so the reader can start again with a new account.
class AccountDeletedScreen extends StatefulWidget {
  const AccountDeletedScreen({super.key});

  @override
  State<AccountDeletedScreen> createState() => _AccountDeletedScreenState();
}

class _AccountDeletedScreenState extends ScreenState<AccountDeletedScreen> {
  @override
  Widget build(BuildContext context) {
    return SuccessView(
      title: 'Account deleted',
      message: 'Your books, marks, chats and account details have been '
          'removed. You can create a new account any time.',
      redirectDestination: 'Sign up',
      isNeutral: true,
      onCountdownComplete: () => context.goNamed(AppRoutes.signup.name),
    );
  }
}
