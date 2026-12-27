import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/signup/view_model/verify_email_view_model.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/otp_page.dart';
import 'package:inkleaf/app/routes/app_routes.dart';

class VerifyEmailScreen extends StatefulWidget {
  final String email;

  const VerifyEmailScreen({required this.email, super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ScreenState<VerifyEmailScreen> {
  late final VerifyEmailViewModel vm =
      factoryViewModel(VerifyEmailViewModel.new);

  @override
  void initState() {
    super.initState();
    // The code was sent on the previous screen, so the wait starts now.
    vm.startTimer();
  }

  Future<bool> _onSubmit(String code) async {
    final verified = await vm.verify(email: widget.email, code: code);
    if (!mounted || !verified) return verified;
    // Verifying signs the user in; clear the sign-up screens behind it.
    context.goNamed(AppRoutes.emailVerified.name);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return MultiStateBuilder(
      states: [
        vm.isLoading,
        vm.errorMessage,
        vm.secondsLeft,
        vm.isResending,
      ],
      builder: (context, values, _) {
        return OtpPage(
          title: 'Check your email',
          leadBeforeEmail: 'Enter the 6-digit code we sent to ',
          email: widget.email,
          isLoading: values[0] as bool,
          errorText: values[1] as String?,
          secondsLeft: values[2] as int,
          isResending: values[3] as bool,
          onBack: context.pop,
          onSubmit: _onSubmit,
          onEdit: vm.clearError,
          onResend: () => vm.resend(email: widget.email),
        );
      },
    );
  }
}
