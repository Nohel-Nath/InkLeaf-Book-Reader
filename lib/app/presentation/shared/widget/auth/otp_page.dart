import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_heading.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_icon_badge.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_scaffold.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/otp_input.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Page for entering a 6-digit emailed code. Used to verify a new account and
/// to confirm a password reset; only the wording and actions differ.
///
/// There is no submit button: the code is checked as soon as the sixth digit
/// is typed, and a spinner shows while it is being checked. If the code is
/// refused, the boxes are emptied so the user can type it again.
class OtpPage extends StatefulWidget {
  final String title;
  final String leadBeforeEmail;
  final String email;
  final String leadAfterEmail;
  final VoidCallback? onBack;

  /// Checks the code. Return true when it was accepted.
  final Future<bool> Function(String code)? onSubmit;

  /// Called when the user starts typing a new code after an error.
  final VoidCallback? onEdit;

  final bool isLoading;
  final String? errorText;

  /// Seconds until a new code can be requested. At 0 the resend link shows.
  final int secondsLeft;
  final bool isResending;
  final VoidCallback? onResend;

  const OtpPage({
    required this.title,
    required this.leadBeforeEmail,
    required this.email,
    this.leadAfterEmail = '',
    this.onBack,
    this.onSubmit,
    this.onEdit,
    this.isLoading = false,
    this.errorText,
    this.secondsLeft = 0,
    this.isResending = false,
    this.onResend,
    super.key,
  });

  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> {
  final GlobalKey<OtpInputState> _otpKey = GlobalKey<OtpInputState>();

  void _onCodeChanged(String code) {
    if (code.isNotEmpty && widget.errorText != null) widget.onEdit?.call();
    if (code.length == OtpInput.length) _submit(code);
  }

  Future<void> _submit(String code) async {
    if (widget.isLoading) return;
    FocusScope.of(context).unfocus();
    final accepted = await (widget.onSubmit?.call(code) ?? Future.value(true));
    if (!mounted || accepted) return;
    _otpKey.currentState?.clear();
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final rest = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$rest';
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null;
    return AuthScaffold(
      onBack: widget.onBack,
      children: [
        const AuthIconBadge(icon: StrokeIcons.mail),
        AuthHeading(
          title: widget.title,
          leadSpans: [
            TextSpan(text: widget.leadBeforeEmail),
            TextSpan(text: widget.email, style: authMailChip),
            TextSpan(text: widget.leadAfterEmail),
          ],
        ),
        const SizedBox(height: dimen_26),
        OtpInput(
          key: _otpKey,
          onChanged: _onCodeChanged,
          hasError: hasError,
        ),
        const SizedBox(height: dimen_10),
        Text(
          hasError ? widget.errorText! : 'The code expires in 2 minutes.',
          style: hasError ? fieldError : fieldHint,
        ),
        const SizedBox(height: dimen_26),
        // Where the button used to be: a spinner while the code is checked.
        SizedBox(
          height: dimen_54,
          child: Center(
            child: widget.isLoading
                ? const SizedBox(
                    width: dimen_28,
                    height: dimen_28,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: brandPrimary,
                    ),
                  )
                : null,
          ),
        ),
        const SizedBox(height: dimen_18),
        Center(child: _buildResendLine()),
      ],
    );
  }

  Widget _buildResendLine() {
    if (widget.isResending) {
      return const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: dimen_14,
            height: dimen_14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: brandPrimary,
            ),
          ),
          SizedBox(width: dimen_8),
          Text('Sending a new code...', style: noteText),
        ],
      );
    }
    if (widget.secondsLeft > 0) {
      return Text.rich(
        TextSpan(
          text: 'Didn\'t get it? Resend in ',
          children: [
            TextSpan(
              text: _formatTime(widget.secondsLeft),
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: brandPrimary,
              ),
            ),
          ],
        ),
        style: noteText,
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Didn\'t get it? ', style: noteText),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onResend,
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: dimen_4),
            child: Text('Resend code', style: linkText),
          ),
        ),
      ],
    );
  }
}
