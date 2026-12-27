import 'package:flutter/widgets.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/services/book_upload_service.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/book_upload_progress.dart';
import 'package:inkleaf/app/domain/entities/book_visibility.dart';
import 'package:inkleaf/app/domain/use_case/delete_book_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_my_books_use_case.dart';
import 'package:inkleaf/app/domain/use_case/set_book_protection_use_case.dart';
import 'package:inkleaf/app/domain/use_case/stop_sharing_book_use_case.dart';
import 'package:inkleaf/app/presentation/modules/home/model/book_item.dart';
import 'package:inkleaf/app/presentation/modules/library/model/library_sort.dart';
import 'package:inkleaf/app/utils/book_failure_message.dart';

class LibraryViewModel extends ViewModel {
  final GetMyBooksUseCase _getMyBooks = getIt<GetMyBooksUseCase>();
  final DeleteBookUseCase _deleteBook = getIt<DeleteBookUseCase>();
  final StopSharingBookUseCase _stopSharing = getIt<StopSharingBookUseCase>();
  final SetBookProtectionUseCase _setBookProtection =
      getIt<SetBookProtectionUseCase>();
  final BookUploadService _uploads = getIt<BookUploadService>();

  /// The text in the search box. Owned here so it survives rebuilds.
  final TextEditingController searchController = TextEditingController();

  /// All of the reader's books. Loading, failure and the loaded list (empty
  /// when they have none) come through this state.
  late final CommandState<List<BookItem>> books =
      createCommandState<List<BookItem>>();

  /// The books as last loaded. While they reload (for example when an upload
  /// finishes) the screen keeps showing them instead of a spinner.
  List<BookItem>? lastBooks;

  /// The order chosen with the chips above the books.
  late final MutableState<LibrarySort> sort =
      createMutableState<LibrarySort>(initialValue: LibrarySort.recentlyRead);

  /// What the reader typed in the search box.
  late final MutableState<String> query =
      createMutableState<String>(initialValue: '');

  BookUploadStage? _lastUploadStage;

  void selectSort(LibrarySort value) => sort.value = value;

  void search(String text) => query.value = text;

  /// The message to show when the books could not be loaded.
  String get loadErrorMessage {
    final error = books.error?.error;
    return error == null
        ? 'Something went wrong. Please try again.'
        : bookErrorMessage(error);
  }

  /// Loads (or reloads) the reader's books.
  Future<void> load() {
    return books.executeExact(
      action: () async {
        final result = await _getMyBooks();
        return switch (result) {
          Ok(:final value) => value.map(BookItem.fromEntity).toList(),
          Error(:final error) => throw error,
        };
      },
      onSuccess: (loaded) => lastBooks = loaded,
    );
  }

  /// Deletes [book]. Returns null on success, or a message to show.
  Future<String?> delete(BookItem book) async {
    final result = await _deleteBook(id: book.id);
    return switch (result) {
      Ok() => null,
      Error(:final error) => bookErrorMessage(error),
    };
  }

  /// Makes [book] Protected, or takes the protection off. Returns null on
  /// success, or a message to show.
  Future<String?> setProtected(
    BookItem book, {
    required bool isProtected,
  }) async {
    final result = await _setBookProtection(
      id: book.id,
      isProtected: isProtected,
    );
    return switch (result) {
      Ok() => null,
      Error(:final error) => bookErrorMessage(error),
    };
  }

  /// Takes [book] out of Explore (back to private). Returns null on success,
  /// or a message to show.
  Future<String?> stopSharing(BookItem book) async {
    final result = await _stopSharing(book.id);
    return switch (result) {
      Ok() => null,
      Error(:final error) => bookErrorMessage(error),
    };
  }

  /// Starts reloading the library whenever an upload creates its book or
  /// finishes, so a new book shows up without the reader having to refresh.
  /// Call once; stopped when the view model is disposed.
  void watchUploads() {
    _uploads.session.addListener(_onUploadChanged);
  }

  void _onUploadChanged() {
    final stage = _uploads.session.value?.progress.stage;
    if (stage == _lastUploadStage) return;
    _lastUploadStage = stage;
    switch (stage) {
      case BookUploadStage.uploading:
      case BookUploadStage.ready:
      case BookUploadStage.failed:
      case BookUploadStage.cancelled:
        load();
      default:
        break;
    }
  }

  /// The books to show: those whose title contains the search text, in the
  /// chosen order.
  List<BookItem> visibleBooks(List<BookItem> all) {
    final text = query.value.trim().toLowerCase();
    final matching = text.isEmpty
        ? List.of(all)
        : all.where((b) => b.title.toLowerCase().contains(text)).toList();

    switch (sort.value) {
      case LibrarySort.recentlyRead:
        // Books never opened come last, newest upload first.
        matching.sort((a, b) {
          final byRead = _newestFirst(a.lastReadAt, b.lastReadAt);
          return byRead != 0 ? byRead : _newestFirst(a.createdAt, b.createdAt);
        });
      case LibrarySort.recentlyUploaded:
        matching.sort((a, b) => _newestFirst(a.createdAt, b.createdAt));
      case LibrarySort.title:
        matching.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
    }
    return matching;
  }

  /// Newer dates first; a missing date counts as oldest.
  static int _newestFirst(DateTime? a, DateTime? b) {
    if (a == null && b == null) return 0;
    if (a == null) return 1;
    if (b == null) return -1;
    return b.compareTo(a);
  }

  /// The line under the page title, e.g. "8 books, 1 public, 1 in review",
  /// or null until the books have loaded.
  String? get summary {
    final all = lastBooks;
    if (all == null) return null;
    final public =
        all.where((b) => b.visibility == BookVisibility.public).length;
    final inReview =
        all.where((b) => b.visibility == BookVisibility.inReview).length;
    return [
      '${all.length} ${all.length == 1 ? 'book' : 'books'}',
      if (public > 0) '$public public',
      if (inReview > 0) '$inReview in review',
    ].join(', ');
  }

  @override
  void dispose() {
    _uploads.session.removeListener(_onUploadChanged);
    searchController.dispose();
    super.dispose();
  }
}
