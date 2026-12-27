import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Stand-in body for a tab whose screen has not been built yet: the screen
/// title and its subtitle, as in the design, and a note underneath.
class TabPlaceholder extends StatelessWidget {
  final String title;
  final String subtitle;

  const TabPlaceholder({
    required this.title,
    required this.subtitle,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        dimen_24,
        dimen_10,
        dimen_24,
        dimen_24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: authTitle),
          const SizedBox(height: dimen_8),
          Text(subtitle, style: authLead),
          const Expanded(
            child: Center(
              child: Text('This screen is coming soon.', style: noteText),
            ),
          ),
        ],
      ),
    );
  }
}
