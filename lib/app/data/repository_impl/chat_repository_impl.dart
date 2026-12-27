import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/data/datasource/remote/chat/chat_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/ask_book_request.dart';
import 'package:inkleaf/app/domain/entities/chat_message_entity.dart';
import 'package:inkleaf/app/domain/entities/chat_thread_entity.dart';
import 'package:inkleaf/app/domain/repository/chat_repository.dart';

class ChatRepositoryImpl implements ChatRepository {
  final ChatRemoteDataSource _dataSource;

  ChatRepositoryImpl(this._dataSource);

  @override
  Future<Result<List<ChatThreadEntity>>> getThreads(String bookId) {
    return _run(() => _dataSource.getThreads(bookId));
  }

  @override
  Future<Result<ChatThreadEntity>> createThread({
    required String bookId,
    required String title,
  }) {
    return _run(() => _dataSource.createThread(bookId: bookId, title: title));
  }

  @override
  Future<Result<void>> deleteThread(String threadId) {
    return _run(() => _dataSource.deleteThread(threadId));
  }

  @override
  Future<Result<List<ChatMessageEntity>>> getMessages(String threadId) {
    return _run(() => _dataSource.getMessages(threadId));
  }

  @override
  Future<Result<ChatMessageEntity>> addMessage({
    required String threadId,
    required ChatRole role,
    required String content,
    List<int> pageRefs = const [],
  }) {
    return _run(
      () => _dataSource.addMessage(
        threadId: threadId,
        role: role,
        content: content,
        pageRefs: pageRefs,
      ),
    );
  }

  @override
  Future<Result<String>> askBook(AskBookRequest request) {
    return _run(() => _dataSource.askBook(request));
  }

  Future<Result<T>> _run<T>(Future<T> Function() action) async {
    try {
      return Result.ok(await action());
    } on Exception catch (e, st) {
      return Result.error(e, st);
    }
  }
}
