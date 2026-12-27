import 'dart:async';

import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/auth_failure.dart';
import 'package:inkleaf/app/core/exceptions/reader_failure.dart';
import 'package:inkleaf/app/core/services/book_cover_service.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/core/exceptions/bookmark_failure.dart';
import 'package:inkleaf/app/domain/entities/book_content_progress.dart';
import 'package:inkleaf/app/domain/entities/bookmark_entity.dart';
import 'package:inkleaf/app/domain/entities/reading_mode.dart';
import 'package:inkleaf/app/domain/entities/reading_progress_entity.dart';
import 'package:inkleaf/app/domain/use_case/add_bookmark_use_case.dart';
import 'package:inkleaf/app/domain/use_case/delete_cached_book_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_bookmarks_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_reading_mode_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_reading_progress_use_case.dart';
import 'package:inkleaf/app/domain/use_case/open_book_content_use_case.dart';
import 'package:inkleaf/app/domain/use_case/remove_bookmark_use_case.dart';
import 'package:inkleaf/app/domain/use_case/save_reading_progress_use_case.dart';
import 'package:inkleaf/app/domain/use_case/verify_password_use_case.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/page_request.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/page_zoom.dart';
import 'package:inkleaf/app/utils/auth_failure_message.dart';
import 'package:inkleaf/app/utils/bookmark_failure_message.dart';
import 'package:inkleaf/app/utils/reader_failure_message.dart';

class ReaderContentViewModel extends ViewModel {
  final String bookId;
  ReaderContentViewModel(this.bookId) {
    zoom.addListener(_scheduleSave);
  }

  final OpenBookContentUseCase _openBookContent =
      getIt<OpenBookContentUseCase>();
  final DeleteCachedBookUseCase _deleteCachedBook =
      getIt<DeleteCachedBookUseCase>();
  final VerifyPasswordUseCase _verifyPassword = getIt<VerifyPasswordUseCase>();
  final GetReadingModeUseCase _getReadingMode = getIt<GetReadingModeUseCase>();
  final GetBookmarksUseCase _getBookmarks = getIt<GetBookmarksUseCase>();
  final AddBookmarkUseCase _addBookmark = getIt<AddBookmarkUseCase>();
  final RemoveBookmarkUseCase _removeBookmark = getIt<RemoveBookmarkUseCase>();
  final GetReadingProgressUseCase _getProgress =
      getIt<GetReadingProgressUseCase>();
  final SaveReadingProgressUseCase _saveProgress =
      getIt<SaveReadingProgressUseCase>();

  /// Where opening the book has got to: finding it, downloading it, ready to
  /// show, or failed.
  late final MutableState<BookContentProgress> content =
      createMutableState<BookContentProgress>(
    initialValue: const BookContentProgress(BookContentStage.loadingBook),
  );

  /// The page the viewer is showing, and how many pages the book has (0 until
  /// the viewer has opened it). Read-only for now.
  late final MutableState<int> currentPage =
      createMutableState<int>(initialValue: 1);

  late final MutableState<int> pageCount =
      createMutableState<int>(initialValue: 0);

  /// The page the seekbar is being dragged to, or null when it is not being
  /// dragged. The page indicator and the seekbar show it instead of
  /// [currentPage] while the thumb is moving.
  late final MutableState<int?> previewPage =
      createMutableState<int?>(initialValue: null);

  /// The last page the controls asked the viewer to show.
  late final MutableState<PageRequest?> pageRequest =
      createMutableState<PageRequest?>(initialValue: null);

  /// The reader's bookmarks in this book, the one made last first.
  late final MutableState<List<BookmarkEntity>> bookmarks =
      createMutableState<List<BookmarkEntity>>(initialValue: const []);

  /// True while a bookmark is being added or removed, so a second tap on the
  /// ribbon waits for the first.
  bool _bookmarkBusy = false;

  late final MutableState<ReadingMode?> readingMode =
      createMutableState<ReadingMode?>(initialValue: null);

  /// The zoom in percent. The Zoom button steps through it, and the page
  /// reports a double tap or a reset when it turns.
  late final MutableState<int> zoom =
      createMutableState<int>(initialValue: 100);

  /// How long the page and zoom must stay still before they are saved, so
  /// flipping through pages sends only the last position.
  static const Duration _saveDelay = Duration(seconds: 2);

  /// How long to wait before sending a failed save again.
  static const Duration _retryDelay = Duration(seconds: 15);

  Future<void>? _progressLoad;
  ReadingProgressEntity? _savedProgress;
  Timer? _saveTimer;

  /// True once the saved position has been applied (or found to be none).
  /// Nothing is saved before that, so opening a book can never overwrite the
  /// position it is about to resume.
  bool _restored = false;
  bool _dirty = false;
  bool _saving = false;
  bool _finished = false;
  bool _disposed = false;

  /// The page the reader was taken back to, for the "Back on page N" bar, or
  /// null when there is nothing to show.
  late final MutableState<int?> resumeNotePage =
      createMutableState<int?>(initialValue: null);

  StreamSubscription<BookContentProgress>? _subscription;

  String get title => content.value.book?.title ?? '';

  String get subtitle => pageCount.value > 0 ? '${pageCount.value} pages' : '';

  String get failureMessage {
    final failure = content.value.failure;
    return failure == null
        ? 'Something went wrong. Please try again.'
        : readerErrorMessage(failure);
  }

  /// A book that is no longer available cannot be fixed by trying again.
  bool get canRetry {
    final failure = content.value.failure;
    return !(failure is ReaderFailure &&
        failure.type == ReaderFailureType.notAvailable);
  }

  /// Opens (or reopens) the book. Leaving the screen cancels a download in
  /// progress.
  void open() {
    _saveTimer?.cancel();
    _restored = false;
    _dirty = false;
    _finished = false;
    _savedProgress = null;
    resumeNotePage.value = null;
    _progressLoad = _loadProgress();
    _subscription?.cancel();
    currentPage.value = 1;
    previewPage.value = null;
    pageCount.value = 0;
    zoom.value = 100;
    readingMode.value = null;
    _loadReadingMode();
    bookmarks.value = const [];
    loadBookmarks();
    passwordError.value = null;
    isUnlocking.value = false;
    passwordController.clear();
    content.value = const BookContentProgress(BookContentStage.loadingBook);
    _listenToContent(isUnlocked: false);
  }

  /// The book is on the phone: if the server has no cover for it yet (a book
  /// added before covers were saved), saves page 1 as its cover.
  void _saveMissingCover(BookContentProgress progress) {
    final path = progress.localPath;
    if (progress.stage != BookContentStage.ready || path == null) return;
    if (!getIt.isRegistered<BookCoverService>()) return;
    unawaited(getIt<BookCoverService>().backfill(bookId, path));
  }

  void _listenToContent({required bool isUnlocked}) {
    _subscription?.cancel();
    _subscription = _openBookContent(bookId, isUnlocked: isUnlocked).listen(
      (progress) {
        content.value = progress;
        _saveMissingCover(progress);
      },
      onError: (Object error) {
        content.value = BookContentProgress.failed(
          error is Exception
              ? error
              : const ReaderFailure(ReaderFailureType.unknown),
        );
      },
    );
  }

  /// The password typed on the lock screen of a Protected book.
  final TextEditingController passwordController = TextEditingController();

  /// Why the password was refused, shown under the field. It goes away when
  /// the reader types again.
  late final MutableState<String?> passwordError =
      createMutableState<String?>(initialValue: null);

  late final MutableState<bool> isUnlocking =
      createMutableState<bool>(initialValue: false);

  /// Checks the typed password against the reader's account through
  /// Supabase. If it is right, the book is opened; if not, the reason shows
  /// under the field. The password is asked again on every open, because
  /// nothing is remembered once this screen closes.
  Future<void> unlock() async {
    final password = passwordController.text;
    if (isUnlocking.value || password.isEmpty) return;
    isUnlocking.value = true;
    passwordError.value = null;
    try {
      final result = await _verifyPassword(password);
      if (_disposed) return;
      switch (result) {
        case Ok():
          passwordController.clear();
          content.value = BookContentProgress(
            BookContentStage.loadingBook,
            book: content.value.book,
          );
          _listenToContent(isUnlocked: true);
        case Error(:final error):
          debugPrint('[Reader] password refused: $error');
          passwordError.value = error is AuthFailure &&
                  error.type == AuthFailureType.invalidCredentials
              ? 'Wrong password. Try again.'
              : authErrorMessage(error);
      }
    } finally {
      if (!_disposed) isUnlocking.value = false;
    }
  }

  /// Whether the page being read is bookmarked.
  bool get isCurrentPageBookmarked =>
      bookmarks.value.any((bookmark) => bookmark.page == currentPage.value);

  /// Loads the reader's bookmarks for this book. If that fails, the ones
  /// already on screen stay.
  Future<void> loadBookmarks() async {
    final result = await _getBookmarks(bookId);
    switch (result) {
      case Ok(:final value):
        bookmarks.value = value;
        debugPrint('[Reader] ${value.length} bookmarks loaded');
      case Error(:final error):
        debugPrint('[Reader] could not load the bookmarks: $error');
    }
  }

  /// The ribbon in the top bar: bookmarks the page being read, or takes the
  /// bookmark off if it already has one. Returns a message to show when it
  /// fails, or null.
  Future<String?> toggleBookmark() async {
    if (_bookmarkBusy || pageCount.value == 0) return null;
    _bookmarkBusy = true;
    try {
      final page = currentPage.value;
      final existing = bookmarks.value
          .where((bookmark) => bookmark.page == page)
          .firstOrNull;

      if (existing != null) {
        final result = await _removeBookmark(existing.id);
        if (result case Error(:final error)) {
          debugPrint('[Reader] could not remove the bookmark on $page: $error');
          return bookmarkErrorMessage(error);
        }
        bookmarks.value = [
          for (final bookmark in bookmarks.value)
            if (bookmark.id != existing.id) bookmark,
        ];
        debugPrint('[Reader] bookmark on page $page removed');
        return null;
      }

      final result = await _addBookmark(bookId: bookId, page: page);
      switch (result) {
        case Ok(:final value):
          // The newest bookmark goes first, like the list from the server.
          bookmarks.value = [value, ...bookmarks.value];
          debugPrint('[Reader] page $page bookmarked');
          return null;
        case Error(:final error):
          debugPrint('[Reader] could not bookmark page $page: $error');
          // Already bookmarked elsewhere (another phone): show it as it is.
          if (error is BookmarkFailure &&
              error.type == BookmarkFailureType.alreadyBookmarked) {
            await loadBookmarks();
            return null;
          }
          return bookmarkErrorMessage(error);
      }
    } finally {
      _bookmarkBusy = false;
    }
  }

  /// The Previous button: turns back one page.
  void previousPage() => _turnTo(currentPage.value - 1, animated: true);

  /// The Next button: turns on one page.
  void nextPage() => _turnTo(currentPage.value + 1, animated: true);

  /// The seekbar is being dragged to [page].
  void previewPageChanged(int page) {
    previewPage.value = page.clamp(1, pageCount.value).toInt();
  }

  /// The seekbar was let go at [page]: go there.
  void goToPage(int page) {
    previewPage.value = null;
    _turnTo(page, animated: false);
  }

  void _turnTo(int page, {required bool animated}) {
    if (pageCount.value == 0) {
      debugPrint('[Reader] turnTo $page ignored: page count not known yet');
      return;
    }
    final target = page.clamp(1, pageCount.value).toInt();
    if (target == currentPage.value) {
      debugPrint('[Reader] turnTo $target ignored: already on it');
      return;
    }
    debugPrint('[Reader] request page $target '
        '(from ${currentPage.value}, animated: $animated)');
    pageRequest.value = PageRequest(target, animated: animated);
  }

  /// The page zoomed or reset itself.
  void setZoom(int percent) => zoom.value = percent;

  /// The Zoom button: 100%, 120%, 140%, 160%, 180%, 200%, then 100% again.
  void cycleZoom() => zoom.value = PageZoom.nextStep(zoom.value);

  /// The viewer opened the PDF.
  void onDocumentReady(int pages) {
    pageCount.value = pages;
    unawaited(_restoreProgress(pages));
  }

  /// The viewer moved to another page.
  void onPageChanged(int? page) {
    debugPrint('[Reader] viewer reports page $page');
    if (page == null) return;
    currentPage.value = page;
    // Turning away from the resumed page closes the "Back on page" bar.
    if (resumeNotePage.value != null && resumeNotePage.value != page) {
      resumeNotePage.value = null;
    }
    _scheduleSave();
  }

  /// "Start from page 1" on the resume bar.
  void startFromFirstPage() {
    resumeNotePage.value = null;
    goToPage(1);
  }

  /// The close button on the resume bar.
  void dismissResumeNote() => resumeNotePage.value = null;

  Future<void> _loadProgress() async {
    final result = await _getProgress(bookId);
    switch (result) {
      case Ok(:final value):
        _savedProgress = value;
        debugPrint('[Reader] saved position: ${value?.lastPage}');
      case Error(:final error):
        debugPrint('[Reader] could not load the reading progress: $error');
    }
  }

  /// Opens the book at the saved page and zoom. A saved page past the end
  /// (the book got shorter) opens at the last page; no progress opens page 1.
  Future<void> _restoreProgress(int pages) async {
    await _progressLoad;
    if (_disposed || _restored) return;
    _restored = true;
    final saved = _savedProgress;
    _finished = saved?.isFinished ?? false;
    // The reader already turned a page while this loaded: leave them be.
    if (saved == null || currentPage.value != 1) return;

    final page = saved.lastPage.clamp(1, pages).toInt();
    if (page > 1) {
      goToPage(page);
      resumeNotePage.value = page;
    }
    // After the jump, which always resets the zoom to 100%.
    final percent = saved.zoomPercent.clamp(100, 400).toInt();
    if (percent != 100) zoom.value = percent;
  }

  /// Saves once the page and zoom have been still for [_saveDelay].
  void _scheduleSave() {
    if (!_restored || pageCount.value == 0) return;
    if (currentPage.value >= pageCount.value) _finished = true;
    _dirty = true;
    _saveTimer?.cancel();
    _saveTimer = Timer(_saveDelay, () => unawaited(flushProgress()));
  }

  /// Sends the position now if it changed. Called when the reader leaves,
  /// when the app goes to the background, and by the save timer. If sending
  /// fails the position stays in memory and is sent again after
  /// [_retryDelay] or on the next change.
  Future<void> flushProgress() async {
    _saveTimer?.cancel();
    _saveTimer = null;
    if (!_dirty || _saving || pageCount.value == 0) return;
    _saving = true;
    _dirty = false;
    final progress = ReadingProgressEntity(
      lastPage: currentPage.value,
      totalPages: pageCount.value,
      zoomPercent: zoom.value,
      isFinished: _finished,
    );
    final result = await _saveProgress(bookId, progress);
    _saving = false;
    if (result case Error(:final error)) {
      debugPrint('[Reader] could not save the reading progress: $error');
      _dirty = true;
      if (!_disposed) {
        _saveTimer = Timer(_retryDelay, () => unawaited(flushProgress()));
      }
      return;
    }
    // Moved on while saving and no save is waiting: send that too, even if
    // the reader has just been left (reading a disposed state is safe).
    if (_dirty && _saveTimer == null) {
      unawaited(flushProgress());
    }
  }

  /// The PDF could not be opened (damaged or password protected). The cached
  /// copy is removed so that trying again downloads a fresh one.
  Future<void> onDocumentFailed() async {
    if (content.value.stage == BookContentStage.failed) return;
    final book = content.value.book;
    await _deleteCachedBook(bookId);
    content.value = BookContentProgress.failed(
      const ReaderFailure(ReaderFailureType.invalidPdf),
      book: book,
    );
  }

  Future<void> _loadReadingMode() async {
    final result = await _getReadingMode();
    readingMode.value = switch (result) {
      Ok(:final value) => value,
      Error() => ReadingMode.swipe,
    };
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(flushProgress());
    _subscription?.cancel();
    passwordController.dispose();
    super.dispose();
  }
}
