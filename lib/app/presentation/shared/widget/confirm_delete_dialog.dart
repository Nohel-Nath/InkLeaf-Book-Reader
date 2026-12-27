import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Asks the reader to confirm a deletion: a red trash badge, a title, an
/// explanation, and Cancel / Delete buttons.
class ConfirmDeleteDialog extends StatelessWidget {
  final String title;
  final String message;

  /// The label of the red confirm button.
  final String confirmLabel;

  const ConfirmDeleteDialog({
    required this.title,
    required this.message,
    this.confirmLabel = 'Delete',
    super.key,
  });

  /// Resolves to true only if the reader confirmed the deletion.
  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Delete',
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => ConfirmDeleteDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
      ),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: surfaceWhite,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: dimen_18),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(dimen_28),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(dimen_24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: dimen_54,
              height: dimen_54,
              margin: const EdgeInsets.only(bottom: dimen_16),
              decoration: BoxDecoration(
                color: dangerSoft,
                borderRadius: BorderRadius.circular(dimen_18),
              ),
              child: const Center(
                child: StrokeIcon(
                  StrokeIcons.trash,
                  size: dimen_26,
                  color: dangerColor,
                ),
              ),
            ),
            Text(title, style: dialogTitle),
            const SizedBox(height: dimen_8),
            Text(message, style: dialogBody),
            const SizedBox(height: dimen_20),
            Row(
              children: [
                Expanded(
                  child: _DialogButton(
                    label: 'Cancel',
                    background: surfaceWhite,
                    foreground: inkPrimary,
                    hasShadow: true,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: dimen_10),
                Expanded(
                  child: _DialogButton(
                    label: confirmLabel,
                    background: dangerColor,
                    foreground: surfaceWhite,
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogButton extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;
  final bool hasShadow;
  final VoidCallback onPressed;

  const _DialogButton({
    required this.label,
    required this.background,
    required this.foreground,
    required this.onPressed,
    this.hasShadow = false,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(dimen_16),
        boxShadow: hasShadow
            ? [
                BoxShadow(
                  color: shadowTint.withValues(alpha: 0.2),
                  offset: const Offset(0, 4),
                  blurRadius: 14,
                  spreadRadius: -6,
                ),
              ]
            : null,
      ),
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(dimen_16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            height: 50,
            child: Center(
              child: Text(
                label,
                style: buttonLabel.copyWith(fontSize: 15, color: foreground),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
