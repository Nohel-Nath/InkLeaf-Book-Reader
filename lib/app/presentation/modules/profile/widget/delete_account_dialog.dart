import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_text_field.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/soft_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Asks for the reader's password before their account is deleted.
///
/// It explains what will be removed and keeps Delete off until a password is
/// typed. A wrong password turns the field red and keeps the dialog open;
/// a correct one closes it with `true`, and the caller deletes the account.
/// Cancel (or Back) closes it with `false`.
class DeleteAccountDialog extends StatefulWidget {
  /// Checks the password. Returns null when it is correct, or the message to
  /// show.
  final Future<String?> Function(String password) onCheckPassword;

  const DeleteAccountDialog({required this.onCheckPassword, super.key});

  /// Resolves to true only when the correct password was given.
  static Future<bool> show(
    BuildContext context, {
    required Future<String?> Function(String password) onCheckPassword,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => DeleteAccountDialog(onCheckPassword: onCheckPassword),
    );
    return confirmed ?? false;
  }

  @override
  State<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<DeleteAccountDialog> {
  final TextEditingController _controller = TextEditingController();

  final MutableState<bool> _isChecking =
      MutableState<bool>(initialValue: false);
  final MutableState<String?> _errorText =
      MutableState<String?>(initialValue: null);
  String _textWhenErrorShown = '';

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _controller.dispose();
    _isChecking.dispose();
    _errorText.dispose();
    super.dispose();
  }

  /// The error goes away as soon as the password is changed. (Delete turns on
  /// with the first letter: the dialog rebuilds whenever the text changes.)
  void _onTextChanged() {
    if (_errorText.value != null && _controller.text != _textWhenErrorShown) {
      _errorText.value = null;
    }
  }

  bool get _canDelete => _controller.text.isNotEmpty && !_isChecking.value;

  Future<void> _delete() async {
    if (!_canDelete) return;
    FocusScope.of(context).unfocus();
    _isChecking.value = true;
    _errorText.value = null;

    final error = await widget.onCheckPassword(_controller.text);
    if (!mounted) return;

    if (error == null) {
      Navigator.of(context).pop(true);
      return;
    }
    _textWhenErrorShown = _controller.text;
    _isChecking.value = false;
    _errorText.value = error;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_controller, _isChecking, _errorText]),
      builder: (context, _) => _buildDialog(),
    );
  }

  Widget _buildDialog() {
    // Back is blocked while the password is being checked.
    return PopScope(
      canPop: !_isChecking.value,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
      },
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
              const Text('Delete your account?', style: dialogTitle),
              const SizedBox(height: dimen_8),
              const Text(
                'This permanently removes your account and everything in it: '
                'your books and their pages, marks, notes, bookmarks, voice '
                'notes, AI chats and profile image. Anything you shared in '
                'Explore disappears too. This cannot be undone.',
                style: dialogBody,
              ),
              const SizedBox(height: dimen_20),
              AuthTextField(
                label: 'Your password',
                placeholder: 'Enter your password',
                icon: StrokeIcons.lock,
                isPassword: true,
                controller: _controller,
                errorText: _errorText.value,
                autofocus: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _delete(),
              ),
              const SizedBox(height: dimen_6),
              Row(
                children: [
                  Expanded(
                    child: SoftButton(
                      label: 'Cancel',
                      onPressed: _isChecking.value
                          ? null
                          : () => Navigator.of(context).pop(false),
                    ),
                  ),
                  const SizedBox(width: dimen_10),
                  Expanded(
                    child: AuthButton(
                      label: 'Delete',
                      isDanger: true,
                      isLoading: _isChecking.value,
                      onPressed: _canDelete ? _delete : null,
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
