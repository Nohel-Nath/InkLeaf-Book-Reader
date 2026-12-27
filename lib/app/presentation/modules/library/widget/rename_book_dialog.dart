import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/modules/home/model/book_item.dart';
import 'package:inkleaf/app/presentation/modules/library/view_model/rename_book_view_model.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_text_field.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Dialog for giving a book a new title.
///
/// It cannot be dismissed by tapping outside it or with the back button; it
/// closes through Cancel, or once the title was saved. Show it with [show],
/// which resolves to true only if the book was renamed.
class RenameBookDialog extends StatefulWidget {
  final BookItem book;

  const RenameBookDialog({required this.book, super.key});

  static Future<bool> show(BuildContext context, BookItem book) async {
    final renamed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => RenameBookDialog(book: book),
    );
    return renamed ?? false;
  }

  @override
  State<RenameBookDialog> createState() => _RenameBookDialogState();
}

class _RenameBookDialogState extends BaseState<RenameBookDialog> {
  late final RenameBookViewModel vm = factoryViewModel(
    () => RenameBookViewModel(widget.book),
  );

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final saved = await vm.save();
    if (!mounted) return;
    if (saved) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    // Back is blocked as well, so the only ways out are Cancel and a
    // successful save.
    return PopScope(
      canPop: false,
      child: Dialog(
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
                  color: brandSoft,
                  borderRadius: BorderRadius.circular(dimen_18),
                ),
                child: const Center(
                  child: StrokeIcon(
                    StrokeIcons.edit,
                    size: dimen_26,
                    color: brandPrimary,
                  ),
                ),
              ),
              const Text('Rename book', style: dialogTitle),
              const SizedBox(height: dimen_8),
              const Text(
                "Change how this book's title appears in your library.",
                style: dialogBody,
              ),
              const SizedBox(height: dimen_20),
              StateBuilder<String?>(
                state: vm.titleError,
                builder: (context, error, _) => AuthTextField(
                  label: 'Book title',
                  placeholder: 'Give this book a name',
                  icon: StrokeIcons.book,
                  controller: vm.title,
                  errorText: error,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) {
                    if (vm.hasChanges.value) _save();
                  },
                ),
              ),
              const SizedBox(height: dimen_6),
              MultiStateBuilder(
                states: [vm.isSaving, vm.hasChanges],
                builder: (context, values, _) {
                  final isSaving = vm.isSaving.value;
                  return Row(
                    children: [
                      Expanded(
                        child: _CancelButton(
                          onPressed: isSaving
                              ? null
                              : () => Navigator.of(context).pop(false),
                        ),
                      ),
                      const SizedBox(width: dimen_10),
                      Expanded(
                        child: AuthButton(
                          label: 'Save',
                          isLoading: isSaving,
                          onPressed:
                              isSaving || !vm.hasChanges.value ? null : _save,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CancelButton extends StatelessWidget {
  final VoidCallback? onPressed;

  const _CancelButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? 0.4 : 1,
      child: Material(
        color: brandSoft,
        borderRadius: BorderRadius.circular(dimen_18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: const SizedBox(
            height: dimen_54,
            child: Center(child: Text('Cancel', style: softButtonLabel)),
          ),
        ),
      ),
    );
  }
}
