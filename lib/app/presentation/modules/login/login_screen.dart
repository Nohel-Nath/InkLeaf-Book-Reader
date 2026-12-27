import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/login/view_model/login_view_model.dart';
import 'package:inkleaf/app/presentation/shared/widget/app_logo/app_icon.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_heading.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_scaffold.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_switch_line.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_text_field.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';
import 'package:inkleaf/app/routes/app_routes.dart';
import 'package:inkleaf/app/routes/open_with_handler.dart';
import 'package:inkleaf/app/routes/post_auth_route.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ScreenState<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  late final LoginViewModel vm = factoryViewModel(LoginViewModel.new);

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Dismisses the keyboard and wipes what was typed, so nothing is left on
  /// this screen when the user comes back to it.
  void _clearForm() {
    FocusManager.instance.primaryFocus?.unfocus();
    _emailController.clear();
    _passwordController.clear();
    vm.clearErrors();
  }

  Future<void> _onLoginTapped() async {
    FocusScope.of(context).unfocus();

    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (!vm.validate(email: email, password: password)) return;

    final outcome = await vm.login(email: email, password: password);
    if (!mounted) return;

    switch (outcome) {
      case LoginOutcome.success:
        final routeName = await resolvePostAuthRouteName();
        if (!mounted) return;
        _clearForm();
        context.goNamed(routeName);
        OpenWithHandler.dispatchPending();
      case LoginOutcome.needsVerification:
        _clearForm();
        context.pushNamed(AppRoutes.verifyEmail.name, extra: email);
      case LoginOutcome.failed:
        final message = vm.errorMessage;
        if (message != null) showError(message: message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      children: [
        const SizedBox(height: 14),
        const AppIcon.small(),
        const SizedBox(height: dimen_28),
        const AuthHeading(
          title: 'Welcome back',
          lead:
              'Log in to pick up your books, marks and chats right where you left them.',
        ),
        const SizedBox(height: dimen_26),
        StateBuilder<String?>(
          state: vm.emailError,
          builder: (context, error, _) => AuthTextField(
            label: 'Email',
            placeholder: 'you@example.com',
            icon: StrokeIcons.mail,
            controller: _emailController,
            errorText: error,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
          ),
        ),
        StateBuilder<String?>(
          state: vm.passwordError,
          builder: (context, error, _) => AuthTextField(
            label: 'Password',
            placeholder: 'At least 8 characters',
            icon: StrokeIcons.key,
            controller: _passwordController,
            errorText: error,
            isPassword: true,
            textInputAction: TextInputAction.done,
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              FocusManager.instance.primaryFocus?.unfocus();
              context.pushNamed(AppRoutes.forgotPassword.name);
            },
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: dimen_4),
              child: Text('Forgot password?', style: linkTextLarge),
            ),
          ),
        ),
        const SizedBox(height: dimen_16),
        StateBuilder<bool>(
          state: vm.isLoading,
          builder: (context, isLoading, _) => AuthButton(
            label: 'Log in',
            isLoading: isLoading,
            onPressed: _onLoginTapped,
          ),
        ),
        AuthSwitchLine(
          prefix: 'New here?',
          actionLabel: 'Create an account',
          onAction: () {
            _clearForm();
            context.pushNamed(AppRoutes.signup.name);
          },
        ),
      ],
    );
  }
}
