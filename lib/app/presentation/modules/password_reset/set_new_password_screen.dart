import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/password_reset/view_model/set_new_password_view_model.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_heading.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_icon_badge.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_scaffold.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_text_field.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/routes/app_routes.dart';
import 'package:inkleaf/app/utils/validators.dart';

class SetNewPasswordScreen extends StatefulWidget {
  const SetNewPasswordScreen({super.key});

  @override
  State<SetNewPasswordScreen> createState() => _SetNewPasswordScreenState();
}

class _SetNewPasswordScreenState extends ScreenState<SetNewPasswordScreen> {
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  late final SetNewPasswordViewModel vm =
      factoryViewModel(SetNewPasswordViewModel.new);

  bool _saved = false;

  @override
  void dispose() {
    if (!_saved) vm.endResetSession();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _onSaveTapped() async {
    FocusScope.of(context).unfocus();

    final password = _passwordController.text;
    final isValid = vm.validate(
      password: password,
      confirmPassword: _confirmController.text,
    );
    if (!isValid) return;

    final saved = await vm.save(newPassword: password);
    if (!mounted) return;

    if (saved) {
      _saved = true;
      // The reset sign-in has been ended, so clear the screens behind.
      context.goNamed(AppRoutes.passwordUpdated.name);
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
          title: 'Set a new password',
          lead:
              'Your code is verified. Choose a new password for your account.',
        ),
        const SizedBox(height: dimen_24),
        StateBuilder<String?>(
          state: vm.passwordError,
          builder: (context, error, _) => AuthTextField(
            label: 'New password',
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
            label: 'Confirm new password',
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
            label: 'Save new password',
            isLoading: isLoading,
            onPressed: _onSaveTapped,
          ),
        ),
      ],
    );
  }
}
