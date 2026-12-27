import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// The pill at the top of the page while the reader chooses where a new voice
/// note's pin goes: what to do, and a way out.
class VoicePlacingBanner extends StatelessWidget {
  final VoidCallback onCancel;

  const VoicePlacingBanner({required this.onCancel, super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 4, 6, 4),
        decoration: BoxDecoration(
          color: hintScrim,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Tap the page where the pin should go',
              maxLines: 1,
              softWrap: false,
              style: readerHint,
            ),
            const SizedBox(width: 6),
            TextButton(
              onPressed: onCancel,
              style: TextButton.styleFrom(
                foregroundColor: snackbarAction,
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}
