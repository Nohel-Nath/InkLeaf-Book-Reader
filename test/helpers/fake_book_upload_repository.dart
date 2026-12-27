import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/book_upload_draft.dart';
import 'package:inkleaf/app/domain/entities/book_upload_ticket.dart';
import 'package:inkleaf/app/domain/repository/book_upload_repository.dart';

/// An in-memory [BookUploadRepository] so tests never touch Supabase.
class FakeBookUploadRepository implements BookUploadRepository {
  /// When set, the matching step fails with this instead of succeeding.
  Exception? createFailure;
  Exception? uploadFailure;
  Exception? completeFailure;

  /// When set, uploading the file waits for it first, so a test can act
  /// while the upload is in progress.
  Future<void>? uploadGate;

  /// Called right after a record is created.
  void Function()? onCreated;

  /// The drafts that reached each step, in order.
  final List<BookUploadDraft> created = [];
  final List<String> uploaded = [];
  final List<String> completed = [];
  final List<String> discarded = [];

  @override
  Future<Result<BookUploadTicket>> createBook(BookUploadDraft draft) async {
    created.add(draft);
    final failure = createFailure;
    if (failure != null) return Result.error(failure);
    final id = 'book-${created.length}';
    onCreated?.call();
    return Result.ok(BookUploadTicket(bookId: id, filePath: 'user-1/$id.pdf'));
  }

  @override
  Future<Result<void>> uploadFile(
    BookUploadTicket ticket,
    BookUploadDraft draft,
  ) async {
    final gate = uploadGate;
    if (gate != null) await gate;
    uploaded.add(ticket.bookId);
    final failure = uploadFailure;
    if (failure != null) return Result.error(failure);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> completeUpload(BookUploadTicket ticket) async {
    completed.add(ticket.bookId);
    final failure = completeFailure;
    if (failure != null) return Result.error(failure);
    return const Result.ok(null);
  }

  @override
  Future<void> discardUpload(BookUploadTicket ticket) async {
    discarded.add(ticket.bookId);
  }
}
