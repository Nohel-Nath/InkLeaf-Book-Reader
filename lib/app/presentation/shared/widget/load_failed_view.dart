import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/soft_button.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Shown when a list could not be loaded: what went wrong, and a button to
/// try again.
class LoadFailedView extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback onRetry;

  const LoadFailedView({
    required this.title,
    required this.message,
    required this.onRetry,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: dimen_12, vertical: 20),
      child: Column(
        children: [
          Text(title, textAlign: TextAlign.center, style: dialogTitle),
          const SizedBox(height: dimen_8),
          Text(message, textAlign: TextAlign.center, style: authLead),
          const SizedBox(height: 20),
          SoftButton(label: 'Try again', onPressed: onRetry),
        ],
      ),
    );
  }
}
