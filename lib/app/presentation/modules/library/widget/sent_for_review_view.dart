import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/lottie/app_lottie.dart';
import 'package:inkleaf/app/presentation/shared/widget/success/success_view.dart';

/// Confirmation shown after a reader sends a book for review: a paper plane
/// flies in and lands on the badge. It goes back to the Library by itself
/// when the countdown ends.
class SentForReviewView extends StatelessWidget {
  const SentForReviewView({super.key});

  /// Opens the confirmation over the current screen.
  static Future<void> show(BuildContext context) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const SentForReviewView()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SuccessView(
      title: 'Sent for review',
      message: 'Our team will check that this is your own work. Until then it '
          'stays private and only you can see it.',
      redirectDestination: 'My Library',
      animation: AppLottieAsset.plane,
      onCountdownComplete: () {
        if (Navigator.of(context).canPop()) Navigator.of(context).pop();
      },
    );
  }
}
