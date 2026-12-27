import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/circle_back_button.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Top bar of the admin screens: an optional round back button, a title with
/// a small line under it, and an optional widget on the right.
class AdminAppBar extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final Widget? trailing;

  const AdminAppBar({
    required this.title,
    this.subtitle,
    this.onBack,
    this.trailing,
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
            if (trailing != null) ...[
              const SizedBox(width: dimen_10),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}
