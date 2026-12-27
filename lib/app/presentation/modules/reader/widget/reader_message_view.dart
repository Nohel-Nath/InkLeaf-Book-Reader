import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/soft_button.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Shown when the book could not be opened: what went wrong, an optional
/// "Try again", and "Back".
class ReaderMessageView extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback? onRetry;
  final VoidCallback onBack;

  const ReaderMessageView({
    required this.title,
    required this.message,
    required this.onBack,
    this.onRetry,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, textAlign: TextAlign.center, style: dialogTitle),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center, style: authLead),
            const SizedBox(height: 24),
            if (onRetry != null) ...[
              SoftButton(label: 'Try again', onPressed: onRetry),
              const SizedBox(height: 12),
            ],
            SoftButton(label: 'Back', isWhite: true, onPressed: onBack),
          ],
        ),
      ),
    );
  }
}
