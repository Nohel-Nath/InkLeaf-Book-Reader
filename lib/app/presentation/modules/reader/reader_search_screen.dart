import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/model/page_text_loader.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/reader_search_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/reader_search_field.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/search_result_tile.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/circle_back_button.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// The Search screen of the Reader: a search box over the book's text, the
/// number of matches, and a list of them with their page numbers.
///
/// Tapping a match closes the screen and hands its page back to the Reader,
/// which goes to it.
class ReaderSearchScreen extends StatefulWidget {
  /// The book's PDF on the phone, whose text is searched.
  final String filePath;
  final int pageCount;

  /// Gives the text of a page. Left out, the text is read from [filePath];
  /// tests pass their own.
  final PageTextLoader? loadPageText;

  const ReaderSearchScreen({
    required this.filePath,
    required this.pageCount,
    this.loadPageText,
    super.key,
  });

  @override
  State<ReaderSearchScreen> createState() => _ReaderSearchScreenState();
}

class _ReaderSearchScreenState extends ScreenState<ReaderSearchScreen> {
  late final ReaderSearchViewModel vm =
      factoryViewModel(ReaderSearchViewModel.new);

  @override
  void initState() {
    super.initState();
    vm.attach(
      pageCount: widget.pageCount,
      loadPageText: widget.loadPageText ?? _readPageText,
    );
  }

  /// The text of [page] from the book's PDF. The Reader has the same file
  /// open, so this shares its loaded document.
  Future<String> _readPageText(int page) async {
    final text = await PdfDocumentRefFile(widget.filePath)
        .resolveListenable()
        .useDocument((document) async {
      final raw = await document.pages[page - 1].loadText();
      return raw?.fullText ?? '';
    });
    return text ?? '';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                dimen_18,
                dimen_4,
                dimen_18,
                dimen_10,
              ),
              child: Row(
                children: [
                  CircleBackButton(onPressed: () => context.pop()),
                  const SizedBox(width: dimen_10),
                  Expanded(
                    child: ReaderSearchField(
                      controller: vm.searchController,
                      onChanged: vm.onQueryChanged,
                      onClear: vm.clear,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: MultiStateBuilder(
                states: [vm.status, vm.hits, vm.scannedPages, vm.shown],
                builder: (context, _, __) => _buildBody(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    return switch (vm.status.value) {
      SearchStatus.idle => const _CenteredNote(
          'Type at least 2 letters to search this book.',
        ),
      SearchStatus.noText =>
        const _CenteredNote('This book has no searchable text.'),
      SearchStatus.failed => _CenteredNote(
          "The book's text couldn't be read.",
          actionLabel: 'Try again',
          onAction: vm.retry,
        ),
      SearchStatus.searching || SearchStatus.done => _buildResults(context),
    };
  }

  Widget _buildResults(BuildContext context) {
    final hits = vm.hits.value;
    final searching = vm.status.value == SearchStatus.searching;
    if (hits.isEmpty && !searching) {
      return _CenteredNote(
        'No matches for "${vm.searchController.text.trim()}".',
      );
    }

    final visible = hits.length < vm.shown.value ? hits.length : vm.shown.value;
    final remaining = hits.length - visible;
    final nextBatch = remaining < ReaderSearchViewModel.pageSize
        ? remaining
        : ReaderSearchViewModel.pageSize;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        dimen_18,
        dimen_2,
        dimen_18,
        dimen_24 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.only(left: dimen_4, bottom: dimen_12),
          child: Text(
            _summary(hits.length, vm.matchedPageCount, searching),
            style: fieldHint,
          ),
        ),
        if (searching)
          Padding(
            padding: const EdgeInsets.only(bottom: dimen_12),
            child: LinearProgressIndicator(
              value: widget.pageCount == 0
                  ? null
                  : vm.scannedPages.value / widget.pageCount,
              color: brandPrimary,
              backgroundColor: brandSoft,
              minHeight: 3,
            ),
          ),
        for (final hit in hits.take(visible))
          SearchResultTile(
            hit: hit,
            onTap: () => context.pop(hit.page),
          ),
        if (remaining > 0)
          Padding(
            padding: const EdgeInsets.only(top: dimen_6),
            child: TextButton(
              onPressed: vm.showMore,
              child: Text('Show $nextBatch more', style: linkText),
            ),
          ),
      ],
    );
  }

  /// "9 matches on 7 pages", or with the progress while pages are still being
  /// read.
  String _summary(int matches, int pages, bool searching) {
    final matchWord = matches == 1 ? 'match' : 'matches';
    final pageWord = pages == 1 ? 'page' : 'pages';
    final base =
        matches == 0 ? 'Searching…' : '$matches $matchWord on $pages $pageWord';
    if (!searching) return base;
    final read = vm.scannedPages.value;
    return matches == 0
        ? 'Searching page $read of ${widget.pageCount}…'
        : '$base so far · page $read of ${widget.pageCount}';
  }
}

/// A short message in the middle of the screen, with an optional button.
class _CenteredNote extends StatelessWidget {
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _CenteredNote(this.text, {this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: dimen_30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center, style: footHint),
            if (actionLabel != null)
              TextButton(
                onPressed: onAction,
                child: Text(actionLabel!, style: linkText),
              ),
          ],
        ),
      ),
    );
  }
}
