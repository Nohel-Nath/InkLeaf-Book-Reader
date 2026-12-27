import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_text_field.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';
import 'package:inkleaf/app/utils/name_formatter.dart';

/// Dialog for changing the user's name.
///
/// It cannot be dismissed by tapping outside it or with the back button; it
/// closes only through Cancel, or after the name was saved. Show it with
/// `showDialog(barrierDismissible: false, ...)`.
class EditNameDialog extends StatefulWidget {
  final String initialName;

  /// Saves the name. Returns null on success, or the message to show.
  final Future<String?> Function(String name) onSave;

  const EditNameDialog({
    required this.initialName,
    required this.onSave,
    super.key,
  });

  @override
  State<EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<EditNameDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialName);

  final MutableState<bool> _isSaving = MutableState<bool>(initialValue: false);
  final MutableState<String?> _errorText =
      MutableState<String?>(initialValue: null);
  String _textWhenErrorShown = '';

  @override
  void initState() {
    super.initState();
    _controller.addListener(_clearErrorWhenEdited);
  }

  @override
  void dispose() {
    _controller.dispose();
    _isSaving.dispose();
    _errorText.dispose();
    super.dispose();
  }

  /// The error goes away as soon as the user changes the text.
  void _clearErrorWhenEdited() {
    if (_errorText.value != null && _controller.text != _textWhenErrorShown) {
      _errorText.value = null;
    }
  }

  Future<void> _save() async {
    if (_isSaving.value) return;
    FocusScope.of(context).unfocus();
    _isSaving.value = true;
    _errorText.value = null;

    final error = await widget.onSave(_controller.text);
    if (!mounted) return;

    if (error == null) {
      Navigator.of(context).pop();
      return;
    }
    _textWhenErrorShown = _controller.text;
    _isSaving.value = false;
    _errorText.value = error;
  }

  @override
  Widget build(BuildContext context) {
    // Back is blocked as well, so the only ways out are Cancel and a
    // successful save.
    return MultiStateBuilder(
      states: [_isSaving, _errorText],
      builder: (context, _, __) => _buildDialog(),
    );
  }

  Widget _buildDialog() {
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
              const Text('Edit name', style: dialogTitle),
              const SizedBox(height: dimen_8),
              const Text(
                'This is how your name appears in the app. '
                'Your email cannot be changed.',
                style: dialogBody,
              ),
              const SizedBox(height: dimen_20),
              AuthTextField(
                label: 'Name',
                placeholder: 'Your name',
                icon: StrokeIcons.user,
                controller: _controller,
                errorText: _errorText.value,
                autofocus: true,
                keyboardType: TextInputType.name,
                textInputAction: TextInputAction.done,
                inputFormatters: [CapitalizeFirstLetterFormatter()],
                onSubmitted: (_) => _save(),
              ),
              const SizedBox(height: dimen_6),
              Row(
                children: [
                  Expanded(
                    child: _CancelButton(
                      onPressed: _isSaving.value
                          ? null
                          : () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: dimen_10),
                  Expanded(
                    child: AuthButton(
                      label: 'Save',
                      isLoading: _isSaving.value,
                      onPressed: _save,
                    ),
                  ),
                ],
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
