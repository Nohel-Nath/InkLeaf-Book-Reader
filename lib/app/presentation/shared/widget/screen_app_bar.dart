import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/circle_back_button.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Top bar of a pushed screen: a round back button and a title.
class ScreenAppBar extends StatelessWidget {
  final String title;

  /// A small line under the title.
  final String? subtitle;
  final VoidCallback? onBack;

  const ScreenAppBar({
    required this.title,
    this.subtitle,
    this.onBack,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: dimen_56),
      child: Padding(
        padding:
            const EdgeInsets.fromLTRB(dimen_18, dimen_4, dimen_18, dimen_10),
        child: Row(
          children: [
            if (onBack != null) ...[
              CircleBackButton(onPressed: onBack),
              const SizedBox(width: dimen_10),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: screenBarTitle),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: fieldHint,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
