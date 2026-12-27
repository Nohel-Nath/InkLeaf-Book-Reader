import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Asks for the words of a text box or sticky note. Resolves to the text, or
/// null if the reader cancelled.
class AnnotationTextDialog extends StatefulWidget {
  final bool isNote;

  const AnnotationTextDialog({required this.isNote, super.key});

  static Future<String?> show(
    BuildContext context, {
    required bool isNote,
  }) {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AnnotationTextDialog(isNote: isNote),
    );
  }

  @override
  State<AnnotationTextDialog> createState() => _AnnotationTextDialogState();
}

class _AnnotationTextDialogState extends State<AnnotationTextDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    Navigator.of(context).pop(text);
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
      child: Padding(
        padding: const EdgeInsets.all(dimen_24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.isNote ? 'Sticky note' : 'Text box',
              style: dialogTitle,
            ),
            const SizedBox(height: dimen_16),
            TextField(
              controller: _controller,
              autofocus: true,
              minLines: 2,
              maxLines: 5,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              style: dialogBody,
              decoration: InputDecoration(
                hintText:
                    widget.isNote ? 'Write your note' : 'Write on the page',
                filled: true,
                fillColor: brandSoft,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: dimen_8),
            Row(
              children: [
                Expanded(
                  child: Material(
                    color: brandSoft,
                    borderRadius: BorderRadius.circular(dimen_18),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      child: const SizedBox(
                        height: 50,
                        child: Center(
                          child: Text('Cancel', style: softButtonLabel),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: dimen_10),
                Expanded(
                  child: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _controller,
                    builder: (context, value, _) {
                      final enabled = value.text.trim().isNotEmpty;
                      return Opacity(
                        opacity: enabled ? 1 : 0.4,
                        child: Material(
                          color: brandPrimary,
                          borderRadius: BorderRadius.circular(dimen_18),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: enabled ? _save : null,
                            child: const SizedBox(
                              height: 50,
                              child: Center(
                                child: Text('Add', style: readerDoneLabel),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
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
