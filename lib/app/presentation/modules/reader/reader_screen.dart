import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/annotation_entity.dart';
import 'package:inkleaf/app/domain/entities/book_content_progress.dart';
import 'package:inkleaf/app/domain/entities/reading_mode.dart';
import 'package:inkleaf/app/domain/entities/voice_note_entity.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/bookmark_entry.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/page_selection.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/reader_chat_args.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/reader_marks_args.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/reader_mode.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/reader_pages_args.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/reader_search_args.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/draw_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/reader_content_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/selection_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/voice_notes_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/annotation_text_dialog.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/draw_panel.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/go_to_page_sheet.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/reader_content_view.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/reader_loading_view.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/reader_message_view.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/reader_panel.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/reader_password_view.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/reader_top_bar.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/resume_snackbar.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/selection_menu.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/voice_placing_banner.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/voice_player_card.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/voice_record_sheet.dart';
import 'package:inkleaf/app/presentation/shared/widget/confirm_delete_dialog.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/routes/app_routes.dart';

part 'reader_screen_navigation.dart';
part 'reader_screen_voice.dart';

/// The Reader for one book: finds it, gets its PDF onto the phone (with a
/// progress view on the first open), then shows its pages.
class ReaderScreen extends StatefulWidget {
  final String bookId;

  const ReaderScreen({required this.bookId, super.key});

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ScreenState<ReaderScreen>
    with WidgetsBindingObserver {
  late final ReaderContentViewModel vm = factoryViewModel(
    () => ReaderContentViewModel(widget.bookId),
  );

  /// Draw mode and the reader's marks on this book.
  late final DrawViewModel draw = factoryViewModel(
    () => DrawViewModel(widget.bookId),
  );

  /// Selecting text to highlight, underline or strike through.
  late final SelectionViewModel selection = factoryViewModel(
    SelectionViewModel.new,
  );

  /// The reader's voice notes on this book: recording, pins and playback.
  late final VoiceNotesViewModel voice = factoryViewModel(
    () => VoiceNotesViewModel(widget.bookId),
  );

  @override
  void initializeListener() {
    draw.saveError.addListener(_onSaveError);
    draw.textRequest.addListener(_onTextRequest);
    draw.mode.addListener(_onModeChanged);
    voice.message.addListener(_onVoiceMessage);
    voice.notice.addListener(_onVoiceNotice);
    selection.notice.addListener(_onSelectionNotice);
    // A selection belongs to the page it was made on.
    vm.currentPage.addListener(selection.clear);
  }

  @override
  void removeListener() {
    draw.saveError.removeListener(_onSaveError);
    draw.textRequest.removeListener(_onTextRequest);
    draw.mode.removeListener(_onModeChanged);
    voice.message.removeListener(_onVoiceMessage);
    voice.notice.removeListener(_onVoiceNotice);
    selection.notice.removeListener(_onSelectionNotice);
    vm.currentPage.removeListener(selection.clear);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    vm.open();
    draw.load();
    voice.load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Sends the position when the app goes to the background, in case it is
  /// never reopened.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      vm.flushProgress();
    }
  }

  @override
  Widget build(BuildContext context) {
    // The keyboard may shrink the screen only while the lock screen is up. In
    // the book it would resize the page (and reset its zoom) whenever the
    // text box or sticky note dialog opens.
    return StateBuilder<BookContentProgress>(
      state: vm.content,
      builder: (context, content, _) => Scaffold(
        backgroundColor: readerBackground,
        resizeToAvoidBottomInset: content.stage != BookContentStage.ready,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              MultiStateBuilder(
                states: [
                  vm.content,
                  vm.pageCount,
                  vm.currentPage,
                  vm.bookmarks,
                ],
                builder: (context, _, __) => ReaderTopBar(
                  title: vm.title,
                  subtitle: vm.subtitle,
                  isBookmarked: vm.isCurrentPageBookmarked,
                  onBack: _leave,
                  onSearch: _openSearch,
                  onVoice: _recordVoiceForPage,
                  onBookmark: _toggleBookmark,
                ),
              ),
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: StateBuilder<BookContentProgress>(
                        state: vm.content,
                        builder: (context, content, _) => _buildBody(content),
                      ),
                    ),
                    Positioned(
                      left: 24,
                      right: 24,
                      bottom: 16,
                      child: StateBuilder<int?>(
                        state: vm.resumeNotePage,
                        builder: (context, page, _) => page == null
                            ? const SizedBox.shrink()
                            : ResumeSnackbar(
                                page: page,
                                onRestart: vm.startFromFirstPage,
                                onDismiss: vm.dismissResumeNote,
                              ),
                      ),
                    ),
                    Positioned.fill(
                      child: StateBuilder<PageSelection?>(
                        state: selection.selection,
                        builder: (context, current, _) => current == null
                            ? const SizedBox.shrink()
                            : _buildSelectionMenu(current),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 10,
                      child: MultiStateBuilder(
                        states: [voice.playback.currentId, voice.notes],
                        builder: (context, _, __) => _buildVoicePlayer(),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      left: 16,
                      right: 16,
                      child: StateBuilder<VoiceNoteEntity?>(
                        state: voice.placing,
                        builder: (context, draft, _) => draft == null
                            ? const SizedBox.shrink()
                            : VoicePlacingBanner(
                                  onCancel: voice.cancelPlacing,
                                ),
                      ),
                    ),
                  ],
                ),
              ),
              MultiStateBuilder(
                states: [
                  vm.content,
                  vm.pageCount,
                  vm.currentPage,
                  vm.previewPage,
                  vm.zoom,
                  draw.mode,
                  draw.tool,
                  draw.inkIndex,
                  draw.strokeSize,
                  draw.strokeOpacity,
                  draw.canUndo,
                  draw.canRedo,
                ],
                builder: (context, _, __) => _buildPanel(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BookContentProgress content) {
    return switch (content.stage) {
      BookContentStage.loadingBook ||
      BookContentStage.downloading =>
        ReaderLoadingView(progress: content),
      BookContentStage.locked => ReaderPasswordView(
          bookTitle: vm.title,
          controller: vm.passwordController,
          error: vm.passwordError,
          isLoading: vm.isUnlocking,
          onUnlock: vm.unlock,
          onBack: () => context.pop(),
        ),
      BookContentStage.failed => ReaderMessageView(
          title: 'Could not open this book',
          message: vm.failureMessage,
          onRetry: vm.canRetry ? vm.open : null,
          onBack: () => context.pop(),
        ),
      BookContentStage.ready => StateBuilder<ReadingMode?>(
          state: vm.readingMode,
          builder: (context, mode, _) {
            // Wait for the mode so the first page is already in the right
            // layout.
            if (mode == null) return ReaderLoadingView(progress: content);
            return Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
              child: ReaderContentView(
                key: ValueKey('${content.localPath}|${mode.name}'),
                filePath: content.localPath!,
                mode: mode,
                zoom: vm.zoom,
                onZoomChanged: vm.setZoom,
                pageRequest: vm.pageRequest,
                onReady: vm.onDocumentReady,
                onPageChanged: vm.onPageChanged,
                onFailed: vm.onDocumentFailed,
                draw: draw,
                selection: selection,
                voice: voice,
              ),
            );
          },
        ),
    };
  }

  /// The controls panel. While drawing it is the draw panel; otherwise the
  /// page, page count and zoom, the Previous and Next buttons, the seekbar and
  /// the Zoom button. While the seekbar is dragged it shows the page being
  /// dragged to.
  Widget _buildPanel() {
    final ready = vm.content.value.stage == BookContentStage.ready;
    if (!ready || vm.pageCount.value == 0) return const SizedBox.shrink();
    if (draw.mode.value == ReaderMode.draw) {
      return DrawPanel(
        tool: draw.tool.value,
        inkIndex: draw.inkIndex.value,
        size: draw.strokeSize.value,
        opacity: draw.strokeOpacity.value,
        onToolSelected: draw.selectTool,
        onInkSelected: draw.selectInk,
        onSizeChanged: draw.setStrokeSize,
        onOpacityChanged: draw.setStrokeOpacity,
        onDone: draw.finishDrawing,
        onUndo: draw.canUndo.value ? draw.undo : null,
        onRedo: draw.canRedo.value ? draw.redo : null,
      );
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
      onPagesTapped: _openPages,
      onMarksTapped: _openMarks,
      onDrawTapped: _startDrawing,
      onAskAiTapped: _openChats,
    );
  }

  /// The Draw button: switches to draw mode, if this reading style can be
  /// drawn on.
  void _startDrawing() {
    final mode = vm.readingMode.value;
    if (mode == null || !ReaderContentView.supportsDrawing(mode)) {
      showError(message: 'Drawing is not available in this page style.');
      return;
    }
    draw.startDrawing();
  }

  /// The menu over selected text: it sits at the top of the page when the text
  /// is in the lower half, and at the bottom otherwise, so it never covers it.
  Widget _buildSelectionMenu(PageSelection current) {
    final atTop = current.points.first.y > 0.5;
    return Align(
      alignment: atTop ? Alignment.topCenter : Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(26, 12, 26, 12),
        child: StateBuilder<int>(
          state: selection.colorIndex,
          builder: (context, colorIndex, _) => SelectionMenu(
            selectedColorIndex: colorIndex,
            onColorSelected: selection.selectColor,
            onHighlight: () => _markSelection(AnnotationType.highlight),
            onUnderline: () => _markSelection(AnnotationType.underline),
            onStrike: () => _markSelection(AnnotationType.strike),
            onNote: _noteOnSelection,
            onVoice: _recordVoiceForSelection,
            onCopy: _copySelection,
            onAskAi: _askAboutSelection,
          ),
        ),
      ),
    );
  }

  ReaderChatArgs? _chatArgs({String? quote}) {
    final filePath = vm.content.value.localPath;
    if (filePath == null || vm.pageCount.value == 0) return null;
    return ReaderChatArgs(
      bookId: widget.bookId,
      bookTitle: vm.title,
      filePath: filePath,
      pageCount: vm.pageCount.value,
      currentPage: vm.currentPage.value,
      quote: quote,
    );
  }

  /// The Ask AI button: opens the reader's chats about this book and, if a
  /// page is chosen in an answer, goes to it.
  Future<void> _openChats() async {
    final args = _chatArgs();
    if (args == null) return;
    final page = await context.pushNamed<int>(
      AppRoutes.readerChats.name,
      extra: args,
    );
    if (!mounted || page == null) return;
    vm.goToPage(page);
  }

  /// "Ask AI" on selected text: starts a new chat about that text.
  Future<void> _askAboutSelection() async {
    final current = selection.selection.value;
    if (current == null) return;
    final args = _chatArgs(quote: current.text);
    if (args == null) return;
    selection.clear();
    final page = await context.pushNamed<int>(
      AppRoutes.readerChat.name,
      extra: args,
    );
    if (!mounted || page == null) return;
    vm.goToPage(page);
  }

  /// Highlight, Underline or Strike: turns the selected text into a mark in
  /// the chosen colour, saves it, and drops the selection.
  void _markSelection(AnnotationType type) {
    final current = selection.selection.value;
    if (current == null) return;
    draw.addTextMark(
      type: type,
      page: current.page,
      points: current.points,
      text: current.text,
      colorIndex: selection.colorIndex.value,
    );
    selection.clear();
  }

  /// Note: asks for the words of a sticky note, placed beside the selection.
  void _noteOnSelection() {
    final current = selection.selection.value;
    if (current == null) return;
    final first = current.points.first;
    draw.textRequest.value = TextRequest(
      page: current.page,
      at: InkPoint(first.x < 0.05 ? 0.03 : first.x - 0.02, first.y),
      isNote: true,
    );
    selection.clear();
  }

  Future<void> _copySelection() async {
    await selection.copy();
    selection.clear();
  }

  /// Entering draw mode drops any selection and any pin being placed.
  void _onModeChanged() {
    if (!draw.isDrawing) return;
    selection.clear();
    voice.cancelPlacing();
  }

  void _onSelectionNotice() {
    final message = selection.notice.value;
    if (message != null) _toast(message);
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  /// A mark could not be loaded, saved or removed: say so, and offer to send
  /// it again. Older messages are cleared so a run of failures shows one.
  void _onSaveError() {
    final message = draw.saveError.value;
    if (!mounted || message == null) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    showError(message: message, onRetry: draw.retry);
  }

  /// A text box or sticky note was placed: ask for its words.
  Future<void> _onTextRequest() async {
    final request = draw.textRequest.value;
    if (request == null || !mounted) return;
    final text = await AnnotationTextDialog.show(
      context,
      isNote: request.isNote,
    );
    if (!mounted) return;
    draw.commitText(request, text);
  }

  /// Set once the back arrow is used, so a second tap while the position is
  /// being sent cannot pop another screen.
  bool _leaving = false;

  /// The back arrow: sends the position first so Home and Library show it
  /// straight away, but never keeps the reader waiting more than a moment.
  /// (The phone's own back gesture is covered by the save in dispose.)
  Future<void> _leave() async {
    if (_leaving) return;
    _leaving = true;
    await vm.flushProgress().timeout(
          const Duration(milliseconds: 1500),
          onTimeout: () {},
        );
    if (mounted) context.pop();
  }
}
