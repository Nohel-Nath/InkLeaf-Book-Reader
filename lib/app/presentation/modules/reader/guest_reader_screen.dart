import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/reading_mode.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/guest_reader_args.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/guest_reader_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/go_to_page_sheet.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/reader_content_view.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/reader_message_view.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/reader_panel.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/reader_top_bar.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';

/// A PDF opened with "Open with" that is read straight from the phone, for
/// someone who is not signed in or whose upload could not start because
/// there is no connection.
///
/// Nothing is uploaded or saved.
/// The Reader looks exactly as it does for a signed-in reader, but only
/// reading, page navigation and zoom work. Tapping Search, the voice note
/// button, Bookmark, Pages, Marks, Draw or Ask AI shows [_lockedMessage]
/// instead. Long-press text selection is off, so there is no selection menu.
class GuestReaderScreen extends StatefulWidget {
  final GuestReaderArgs args;

  const GuestReaderScreen({required this.args, super.key});

  @override
  State<GuestReaderScreen> createState() => _GuestReaderScreenState();
}

class _GuestReaderScreenState extends ScreenState<GuestReaderScreen> {
  late final GuestReaderViewModel vm = factoryViewModel(
    () => GuestReaderViewModel(widget.args.document),
  );

  static const String _lockedMessage =
      'You need to sign up or log in and connect to the internet to access '
      'these features.';

  /// Any feature a guest cannot use: says what is needed, for five seconds.
  void _locked() {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          content: Text(_lockedMessage),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 5),
        ),
      );
  }

  /// Back goes where the opener said: Login for a guest, who can sign in or
  /// sign up there, or Home for a signed-in reader.
  void _leave() => context.goNamed(widget.args.leaveToRouteName);

  Future<void> _openGoToPage() async {
    if (vm.pageCount.value == 0) return;
    final page = await GoToPageSheet.show(
      context,
      currentPage: vm.currentPage.value,
      pageCount: vm.pageCount.value,
    );
    if (!mounted || page == null) return;
    vm.goToPage(page);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: readerBackground,
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              MultiStateBuilder(
                states: [vm.pageCount],
                builder: (context, _, __) => ReaderTopBar(
                  title: vm.title,
                  subtitle: vm.subtitle,
                  isBookmarked: false,
                  onBack: _leave,
                  onSearch: _locked,
                  onVoice: _locked,
                  onBookmark: _locked,
                ),
              ),
              Expanded(
                child: StateBuilder<bool>(
                  state: vm.failed,
                  builder: (context, failed, _) =>
                      failed ? _buildFailure() : _buildPages(),
                ),
              ),
              MultiStateBuilder(
                states: [
                  vm.failed,
                  vm.pageCount,
                  vm.currentPage,
                  vm.previewPage,
                  vm.zoom,
                ],
                builder: (context, _, __) => _buildPanel(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFailure() {
    return ReaderMessageView(
      title: 'Could not open this PDF',
      message: 'The file may be damaged or protected with a password.',
      onBack: _leave,
    );
  }

  /// The pages. `draw`, `selection` and `voice` are left out, which is what
  /// turns off drawing, long-press text selection (and so Copy) and voice pins.
  Widget _buildPages() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
      child: ReaderContentView(
        key: ValueKey(widget.args.document.path),
        filePath: widget.args.document.path,
        mode: ReadingMode.swipe,
        zoom: vm.zoom,
        onZoomChanged: vm.setZoom,
        pageRequest: vm.pageRequest,
        onReady: vm.onDocumentReady,
        onPageChanged: vm.onPageChanged,
        onFailed: vm.onDocumentFailed,
      ),
    );
  }

  Widget _buildPanel() {
    if (vm.failed.value || vm.pageCount.value == 0) {
      return const SizedBox.shrink();
    }
    return ReaderPanel(
      page: vm.previewPage.value ?? vm.currentPage.value,
      pageCount: vm.pageCount.value,
      zoom: vm.zoom.value,
      onPrevious: vm.previousPage,
      onNext: vm.nextPage,
      onPageScrubbed: vm.previewPageChanged,
      onPageScrubEnd: vm.goToPage,
      onZoomTapped: vm.cycleZoom,
      onPageTapped: _openGoToPage,
      onPagesTapped: _locked,
      onMarksTapped: _locked,
      onDrawTapped: _locked,
      onAskAiTapped: _locked,
    );
  }
}
