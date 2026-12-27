import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/signup/view_model/signup_view_model.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_heading.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_scaffold.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_switch_line.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_text_field.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/routes/app_routes.dart';
import 'package:inkleaf/app/utils/validators.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ScreenState<SignupScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  late final SignupViewModel vm = factoryViewModel(SignupViewModel.new);

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  /// Dismisses the keyboard and wipes what was typed, so nothing is left on
  /// this screen when the user comes back to it.
  void _clearForm() {
    FocusManager.instance.primaryFocus?.unfocus();
    _emailController.clear();
    _passwordController.clear();
    _confirmController.clear();
    vm.clearErrors();
  }

  Future<void> _onCreateAccountTapped() async {
    FocusScope.of(context).unfocus();

    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final isValid = vm.validate(
      email: email,
      password: password,
      confirmPassword: _confirmController.text,
    );
    if (!isValid) return;

    final created = await vm.register(email: email, password: password);
    if (!mounted) return;

    if (created) {
      _clearForm();
      context.pushNamed(AppRoutes.verifyEmail.name, extra: email);
    } else {
      final message = vm.errorMessage;
      if (message != null) showError(message: message);
    }
  }

  /// Goes back to Log in. After an account is deleted this screen is the
  /// only one in the stack (it was opened with go, not push), so there is
  /// nothing to pop and Log in is opened instead.
  void _goBackToLogin() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(AppRoutes.login.name);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      onBack: _goBackToLogin,
      children: [
        const AuthHeading(
          title: 'Create your account',
          lead: "We'll email you a 6-digit code to confirm it's really you.",
        ),
        const SizedBox(height: dimen_24),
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
            hint: Validators.passwordHint,
            textInputAction: TextInputAction.next,
          ),
        ),
        StateBuilder<String?>(
          state: vm.confirmPasswordError,
          builder: (context, error, _) => AuthTextField(
            label: 'Confirm password',
            placeholder: 'Type it again',
            icon: StrokeIcons.key,
            controller: _confirmController,
            errorText: error,
            isPassword: true,
            textInputAction: TextInputAction.done,
          ),
        ),
        const SizedBox(height: dimen_8),
        StateBuilder<bool>(
          state: vm.isLoading,
          builder: (context, isLoading, _) => AuthButton(
            label: 'Create account',
            isLoading: isLoading,
            onPressed: _onCreateAccountTapped,
          ),
        ),
        AuthSwitchLine(
          prefix: 'Already have an account?',
          actionLabel: 'Log in',
          onAction: () {
            _clearForm();
            _goBackToLogin();
          },
        ),
      ],
    );
  }
}
