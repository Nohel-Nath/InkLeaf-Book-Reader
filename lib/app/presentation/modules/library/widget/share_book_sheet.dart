import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/use_case/submit_book_for_review_use_case.dart';
import 'package:inkleaf/app/presentation/modules/home/model/book_item.dart';
import 'package:inkleaf/app/presentation/modules/library/view_model/share_book_view_model.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_text_field.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/option_tile.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Bottom sheet for asking to share the reader's own notes or writing in
/// Explore. Only work the reader made themselves can be sent, and the admin
/// reviews it before anyone else can see it. Closes with true once the
/// request was sent.
class ShareBookSheet extends StatefulWidget {
  final BookItem book;

  const ShareBookSheet({required this.book, super.key});

  static Future<bool> show(BuildContext context, BookItem book) async {
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      barrierColor: scrimColor,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      builder: (_) => ShareBookSheet(book: book),
    );
    return sent ?? false;
  }

  @override
  State<ShareBookSheet> createState() => _ShareBookSheetState();
}

class _ShareBookSheetState extends BaseState<ShareBookSheet> {
  late final ShareBookViewModel vm = factoryViewModel(
    () => ShareBookViewModel(widget.book),
  );

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    final sent = await vm.send();
    if (!mounted) return;
    if (sent) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: surfaceWhite,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              dimen_20,
              dimen_10,
              dimen_20,
              30,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: dimen_42,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: dimen_16),
                    decoration: BoxDecoration(
                      color: grabHandle,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const Text('Share in Explore', style: dialogTitle),
                const SizedBox(height: dimen_4),
                Text(widget.book.title, style: sheetLead),
                const SizedBox(height: dimen_10),
                StateBuilder<SharedWorkKind>(
                  state: vm.kind,
                  builder: (context, selected, _) => Text(
                    selected == SharedWorkKind.other
                        ? 'Share a published book only if it is free to '
                            'share: its copyright has ended, it has an open '
                            'licence, or you have permission. Tell us which '
                            'edition it is, so our team can check before it '
                            'goes live.'
                        : 'This is only for notes or writing you made '
                            'yourself. Books, chapters or slides written by '
                            "other people can't be shared here, even if you "
                            'own a copy. Our team checks everything before '
                            'it goes live.',
                    style: dialogBody,
                  ),
                ),
                const SizedBox(height: dimen_6),
                StateBuilder<SharedWorkKind>(
                  state: vm.kind,
                  builder: (context, selected, _) => Column(
                    children: [
                      OptionTile(
                        label: 'My own notes',
                        caption: 'Class notes, summaries, formula sheets',
                        selected: selected == SharedWorkKind.notes,
                        onTap: () => vm.selectKind(SharedWorkKind.notes),
                      ),
                      OptionTile(
                        label: 'My own writing',
                        caption: 'A blog post, article or essay',
                        selected: selected == SharedWorkKind.writing,
                        onTap: () => vm.selectKind(SharedWorkKind.writing),
                      ),
                      OptionTile(
                        label: 'Other',
                        caption: 'A published book that is free to share',
                        selected: selected == SharedWorkKind.other,
                        onTap: () => vm.selectKind(SharedWorkKind.other),
                      ),
                      if (selected == SharedWorkKind.other)
                        _PublishedBookFields(vm: vm),
                    ],
                  ),
                ),
                const SizedBox(height: dimen_12),
                _DescriptionField(controller: vm.description),
                const SizedBox(height: dimen_12),
                MultiStateBuilder(
                  states: [vm.agreed, vm.kind],
                  builder: (context, _, __) => _AgreeRow(
                    agreed: vm.agreed.value,
                    isOther: vm.kind.value == SharedWorkKind.other,
                    onTap: vm.toggleAgreed,
                  ),
                ),
                StateBuilder<String?>(
                  state: vm.error,
                  builder: (context, message, _) => message == null
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(top: dimen_10),
                          child: Text(
                            message,
                            style: fieldHint.copyWith(color: dangerColor),
                          ),
                        ),
                ),
                const SizedBox(height: dimen_16),
                MultiStateBuilder(
                  states: [vm.agreed, vm.isSending],
                  builder: (context, _, __) => AuthButton(
                    label: 'Send for review',
                    isLoading: vm.isSending.value,
                    onPressed:
                        vm.agreed.value && !vm.isSending.value ? _send : null,
                  ),
                ),
                const SizedBox(height: dimen_12),
                const Text(
                  'While it is in review, only you can see it. If it is '
                  'approved it appears under Readers\' notes in Explore.',
                  textAlign: TextAlign.center,
                  style: fieldHint,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The details of a published book, shown when "Other" is chosen: its title,
/// author, edition, publisher and year. They are what the admin checks the
/// copyright against.
class _PublishedBookFields extends StatelessWidget {
  final ShareBookViewModel vm;

  const _PublishedBookFields({required this.vm});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: dimen_16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StateBuilder<String?>(
            state: vm.titleError,
            builder: (context, error, _) => AuthTextField(
              label: 'Book title',
              placeholder: 'The title as published',
              icon: StrokeIcons.book,
              controller: vm.title,
              errorText: error,
              textInputAction: TextInputAction.next,
            ),
          ),
          StateBuilder<String?>(
            state: vm.authorError,
            builder: (context, error, _) => AuthTextField(
              label: 'Author or writer name',
              placeholder: 'Who wrote it',
              icon: StrokeIcons.feather,
              controller: vm.author,
              errorText: error,
              textInputAction: TextInputAction.next,
            ),
          ),
          StateBuilder<String?>(
            state: vm.editionError,
            builder: (context, error, _) => AuthTextField(
              label: 'Book edition',
              placeholder: 'For example, Samuel Moore translation',
              hint: 'The same book can be free in one edition and still '
                  'under copyright in another.',
              icon: StrokeIcons.openBook,
              controller: vm.edition,
              errorText: error,
              textInputAction: TextInputAction.next,
            ),
          ),
          StateBuilder<String?>(
            state: vm.publisherError,
            builder: (context, error, _) => AuthTextField(
              label: 'Publisher (optional)',
              placeholder: 'Publisher name',
              icon: StrokeIcons.library,
              controller: vm.publisher,
              errorText: error,
              textInputAction: TextInputAction.next,
            ),
          ),
          StateBuilder<String?>(
            state: vm.yearError,
            builder: (context, error, _) => AuthTextField(
              label: 'Publication year (optional)',
              placeholder: 'Year of this edition',
              icon: StrokeIcons.clock,
              controller: vm.publicationYear,
              errorText: error,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
            ),
          ),
        ],
      ),
    );
  }
}

class _DescriptionField extends StatelessWidget {
  final TextEditingController controller;

  const _DescriptionField({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(dimen_16),
        border: Border.all(color: lineColor, width: 1.5),
      ),
      child: TextField(
        controller: controller,
        minLines: 2,
        maxLines: 4,
        maxLength: 500,
        cursorColor: brandPrimary,
        style: textAreaInput,
        decoration: const InputDecoration(
          isCollapsed: true,
          counterText: '',
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(
            horizontal: dimen_14,
            vertical: dimen_12,
          ),
          hintText: 'A short description for readers (optional)',
          hintStyle: textAreaPlaceholder,
        ),
      ),
    );
  }
}

/// The "I made this myself" tick box.
class _AgreeRow extends StatelessWidget {
  final bool agreed;

  /// What is being confirmed: own work, or the right to share a published
  /// book.
  final bool isOther;
  final VoidCallback onTap;

  const _AgreeRow({
    required this.agreed,
    required this.isOther,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: agreed,
      child: Material(
        color: softSurface,
        borderRadius: BorderRadius.circular(dimen_16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(dimen_14),
            child: Row(
              children: [
                Icon(
                  agreed ? Icons.check_box : Icons.check_box_outline_blank,
                  color: brandPrimary,
                ),
                const SizedBox(width: dimen_10),
                Expanded(
                  child: Text(
                    isOther
                        ? 'This book is free to share: its copyright has '
                            'ended, it has an open licence, or I have '
                            'permission from the rights holder.'
                        : "I made this myself. It doesn't copy a book or "
                            "anyone else's work.",
                    style: radioLabel,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
