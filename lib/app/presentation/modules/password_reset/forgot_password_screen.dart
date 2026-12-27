import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/password_reset/view_model/forgot_password_view_model.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_heading.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_icon_badge.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_scaffold.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_text_field.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/routes/app_routes.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ScreenState<ForgotPasswordScreen> {
  final TextEditingController _emailController = TextEditingController();

  late final ForgotPasswordViewModel vm =
      factoryViewModel(ForgotPasswordViewModel.new);

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _onSendCodeTapped() async {
    FocusScope.of(context).unfocus();

    final email = _emailController.text.trim();
    if (!vm.validate(email)) return;

    final sent = await vm.sendCode(email: email);
    if (!mounted) return;

    if (sent) {
      context.pushNamed(AppRoutes.resetCode.name, extra: email);
    } else {
      final message = vm.errorMessage;
      if (message != null) showError(message: message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      onBack: context.pop,
      children: [
        const AuthIconBadge(icon: StrokeIcons.key),
        const AuthHeading(
          title: 'Forgot your password?',
          lead:
              "Enter the email you signed up with and we'll send you a 6-digit code.",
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
            textInputAction: TextInputAction.done,
          ),
        ),
        const SizedBox(height: dimen_8),
        StateBuilder<bool>(
          state: vm.isLoading,
          builder: (context, isLoading, _) => AuthButton(
            label: 'Send code',
            isLoading: isLoading,
            onPressed: _onSendCodeTapped,
          ),
        ),
      ],
    );
  }
}
