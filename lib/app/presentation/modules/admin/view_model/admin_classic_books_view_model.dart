import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/classic_book_entity.dart';
import 'package:inkleaf/app/domain/use_case/delete_classic_book_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_classic_books_use_case.dart';
import 'package:inkleaf/app/utils/classic_book_failure_message.dart';

class AdminClassicBooksViewModel extends ViewModel {
  final GetClassicBooksUseCase _getClassicBooks =
      getIt<GetClassicBooksUseCase>();
  final DeleteClassicBookUseCase _deleteClassicBook =
      getIt<DeleteClassicBookUseCase>();

  late final CommandState<List<ClassicBookEntity>> books =
      createCommandState<List<ClassicBookEntity>>();

  /// Loads (or reloads) the list of classic books.
  Future<void> load() {
    return books.executeExact(
      action: () async {
        final result = await _getClassicBooks();
        return switch (result) {
          Ok(:final value) => value,
          Error(:final error) => throw error,
        };
      },
    );
  }

  /// The message to show when the list could not be loaded.
  String get loadErrorMessage {
    final error = books.error?.error;
    return error == null
        ? 'Something went wrong. Please try again.'
        : classicBookErrorMessage(error);
  }

  /// Deletes [book]. Returns null on success, or a message to show.
  Future<String?> delete(ClassicBookEntity book) async {
    final result = await _deleteClassicBook(id: book.id);
    return switch (result) {
      Ok() => null,
      Error(:final error) => classicBookErrorMessage(error),
    };
  }
}
