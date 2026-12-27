import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/classic_book_entity.dart';
import 'package:inkleaf/app/domain/entities/free_reason.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/admin/view_model/admin_edit_classic_view_model.dart';
import 'package:inkleaf/app/presentation/modules/admin/widget/admin_app_bar.dart';
import 'package:inkleaf/app/presentation/modules/admin/widget/free_reason_options.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_text_field.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';

/// Form for changing the details of an existing classic book. The PDF
/// itself is not changed here.
class AdminEditClassicScreen extends StatefulWidget {
  final ClassicBookEntity book;

  const AdminEditClassicScreen({required this.book, super.key});

  @override
  State<AdminEditClassicScreen> createState() => _AdminEditClassicScreenState();
}

class _AdminEditClassicScreenState extends ScreenState<AdminEditClassicScreen> {
  late final AdminEditClassicViewModel vm = factoryViewModel(
    () => AdminEditClassicViewModel(widget.book),
  );

  Future<void> _onSaveTapped() async {
    FocusScope.of(context).unfocus();

    final saved = await vm.save();
    if (!mounted) return;

    if (saved) {
      context.pop(true);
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
            AdminAppBar(
              title: 'Edit classic book',
              subtitle: widget.book.title,
              onBack: () => context.pop(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  dimen_18,
                  dimen_10,
                  dimen_18,
                  dimen_24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    StateBuilder<String?>(
                      state: vm.titleError,
                      builder: (context, error, _) => AuthTextField(
                        label: 'Title',
                        placeholder: 'Book title',
                        icon: StrokeIcons.book,
                        controller: vm.title,
                        errorText: error,
                        textInputAction: TextInputAction.next,
                      ),
                    ),
                    StateBuilder<String?>(
                      state: vm.authorError,
                      builder: (context, error, _) => AuthTextField(
                        label: 'Author',
                        placeholder: 'Author name',
                        icon: StrokeIcons.feather,
                        controller: vm.author,
                        errorText: error,
                        textInputAction: TextInputAction.next,
                      ),
                    ),
                    StateBuilder<String?>(
                      state: vm.yearError,
                      builder: (context, error, _) => AuthTextField(
                        label: 'First published',
                        placeholder: 'Year',
                        icon: StrokeIcons.clock,
                        controller: vm.firstPublished,
                        errorText: error,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                      ),
                    ),
                    StateBuilder<FreeReason>(
                      state: vm.reason,
                      builder: (context, selected, _) => FreeReasonOptions(
                        selected: selected,
                        onSelected: vm.selectReason,
                      ),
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
              child: MultiStateBuilder(
                states: [vm.isSaving, vm.hasChanges],
                builder: (context, values, _) {
                  final isSaving = vm.isSaving.value;
                  return AuthButton(
                    label: 'Save changes',
                    isLoading: isSaving,
                    onPressed:
                        isSaving || !vm.hasChanges.value ? null : _onSaveTapped,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
