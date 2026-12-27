import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/svg_icon/svg_icons.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// "Back on page 30" with a "Start from page 1" action and a close button.
class ResumeSnackbar extends StatelessWidget {
  final int page;
  final VoidCallback onRestart;
  final VoidCallback onDismiss;

  const ResumeSnackbar({
    required this.page,
    required this.onRestart,
    required this.onDismiss,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      decoration: BoxDecoration(
        color: inkPrimary,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x73000000),
            offset: Offset(0, 14),
            blurRadius: 26,
            spreadRadius: -10,
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Back on page $page',
              maxLines: 1,
              softWrap: false,
              style: readerSnackText,
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: onRestart,
            borderRadius: BorderRadius.circular(8),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Text('Start from page 1', style: readerSnackAction),
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: 'Dismiss',
            child: InkWell(
              onTap: onDismiss,
              customBorder: const CircleBorder(),
              child: const SizedBox(
                width: 30,
                height: 30,
                child: Center(
                  child: SvgIcon(SvgIcons.x, size: 17, color: surfaceWhite),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
