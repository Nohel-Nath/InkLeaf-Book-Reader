import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/model/picked_document.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/upload/view_model/add_book_view_model.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_text_field.dart';
import 'package:inkleaf/app/presentation/shared/widget/file_drop_box.dart';
import 'package:inkleaf/app/presentation/shared/widget/screen_app_bar.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';
import 'package:inkleaf/app/routes/app_routes.dart';

/// Add a book: choose the PDF, name it, and start the upload. New books are
/// private to the reader who uploads them.
class AddBookScreen extends StatefulWidget {
  const AddBookScreen({super.key});

  @override
  State<AddBookScreen> createState() => _AddBookScreenState();
}

class _AddBookScreenState extends ScreenState<AddBookScreen> {
  late final AddBookViewModel vm = factoryViewModel(AddBookViewModel.new);

  void _onUploadTapped() {
    FocusScope.of(context).unfocus();

    if (vm.startUpload()) {
      context.pushReplacementNamed(AppRoutes.uploading.name);
      return;
    }
    final message = vm.errorMessage;
    if (message != null) showError(message: message);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ScreenAppBar(title: 'Add a book', onBack: () => context.pop()),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  dimen_18,
                  dimen_4,
                  dimen_18,
                  dimen_24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    MultiStateBuilder(
                      states: [vm.file, vm.fileError],
                      builder: (context, values, _) {
                        final PickedDocument? chosen = vm.file.value;
                        return FileDropBox(
                          name: chosen?.name,
                          hint: vm.fileHint,
                          errorText: vm.fileError.value,
                          onChange: vm.chooseFile,
                        );
                      },
                    ),
                    StateBuilder<String?>(
                      state: vm.titleError,
                      builder: (context, error, _) => AuthTextField(
                        label: 'Book title',
                        placeholder: 'Give this book a name',
                        icon: StrokeIcons.book,
                        controller: vm.title,
                        errorText: error,
                        hint: "Many PDFs don't include a title, so name it the "
                            "way you'll recognise it.",
                        textInputAction: TextInputAction.done,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: dimen_4),
                      child: _PrivacyTip(),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                dimen_18,
                dimen_12,
                dimen_18,
                math.max(28, bottomInset),
              ),
              child: AuthButton(
                label: 'Upload book',
                icon: StrokeIcons.upload,
                onPressed: _onUploadTapped,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Reminder that a new book is private to its owner.
class _PrivacyTip extends StatelessWidget {
  const _PrivacyTip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: dimen_16,
        vertical: dimen_14,
      ),
      decoration: BoxDecoration(
        color: brandSoft,
        borderRadius: BorderRadius.circular(dimen_18),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StrokeIcon(StrokeIcons.lock, size: dimen_19, color: tipInk),
          SizedBox(width: dimen_12),
          Expanded(
            child: Text(
              "New books are private and only you can see them. If it's your "
              'own notes or writing, you can later share it in Explore.',
              style: tipTextBrand,
            ),
          ),
        ],
      ),
    );
  }
}
