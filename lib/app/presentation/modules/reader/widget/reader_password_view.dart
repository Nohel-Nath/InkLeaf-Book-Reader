import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_text_field.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/soft_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Shown in place of a Protected book: asks for the reader's account
/// password and opens the book only once Supabase accepts it.
class ReaderPasswordView extends StatelessWidget {
  final String bookTitle;
  final TextEditingController controller;
  final DataState<String?> error;
  final DataState<bool> isLoading;
  final VoidCallback onUnlock;
  final VoidCallback onBack;

  const ReaderPasswordView({
    required this.bookTitle,
    required this.controller,
    required this.error,
    required this.isLoading,
    required this.onUnlock,
    required this.onBack,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: dimen_54,
                height: dimen_54,
                margin: const EdgeInsets.only(bottom: dimen_16),
                decoration: BoxDecoration(
                  color: brandSoft,
                  borderRadius: BorderRadius.circular(dimen_18),
                ),
                child: const Center(
                  child: StrokeIcon(
                    StrokeIcons.lock,
                    size: dimen_26,
                    color: brandPrimary,
                  ),
                ),
              ),
            ),
            const Text(
              'This book is protected',
              textAlign: TextAlign.center,
              style: dialogTitle,
            ),
            const SizedBox(height: dimen_8),
            Text(
              bookTitle.isEmpty
                  ? 'Enter your account password to open it.'
                  : 'Enter your account password to open $bookTitle.',
              textAlign: TextAlign.center,
              style: authLead,
            ),
            const SizedBox(height: dimen_24),
            StateBuilder<String?>(
              state: error,
              builder: (context, message, _) => AuthTextField(
                label: 'Password',
                placeholder: 'Your password',
                icon: StrokeIcons.key,
                isPassword: true,
                controller: controller,
                errorText: message,
                autofocus: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => onUnlock(),
              ),
            ),
            const SizedBox(height: dimen_6),
            StateBuilder<bool>(
              state: isLoading,
              builder: (context, loading, _) => AuthButton(
                label: 'Unlock',
                isLoading: loading,
                onPressed: loading ? null : onUnlock,
              ),
            ),
            const SizedBox(height: dimen_12),
            SoftButton(label: 'Back', isWhite: true, onPressed: onBack),
          ],
        ),
      ),
    );
  }
}
