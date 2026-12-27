import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/chat_thread_entity.dart';
import 'package:inkleaf/app/domain/use_case/delete_chat_thread_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_chat_threads_use_case.dart';
import 'package:inkleaf/app/utils/chat_failure_message.dart';

/// The list of the reader's chats about one book.
class ReaderChatsViewModel extends ViewModel {
  final GetChatThreadsUseCase _getThreads = getIt<GetChatThreadsUseCase>();
  final DeleteChatThreadUseCase _deleteThread =
      getIt<DeleteChatThreadUseCase>();

  /// The chats, newest first. Null while they are being loaded.
  late final MutableState<List<ChatThreadEntity>?> threads =
      createMutableState<List<ChatThreadEntity>?>(initialValue: null);

  /// Why the chats could not be loaded, or null.
  late final MutableState<String?> loadError =
      createMutableState<String?>(initialValue: null);

  Future<void> load(String bookId) async {
    loadError.value = null;
    final result = await _getThreads(bookId);
    switch (result) {
      case Ok(:final value):
        threads.value = value;
      case Error(:final error):
        debugPrint('[Chats] could not load the chats: $error');
        loadError.value = chatErrorMessage(error);
        threads.value ??= const [];
    }
  }

  /// Removes [thread]. Returns a message to show when it fails, or null.
  Future<String?> delete(ChatThreadEntity thread) async {
    final result = await _deleteThread(thread.id);
    if (result case Error(:final error)) {
      debugPrint('[Chats] could not delete the chat: $error');
      return chatErrorMessage(error);
    }
    threads.value = [
      for (final item in threads.value ?? const <ChatThreadEntity>[])
        if (item.id != thread.id) item,
    ];
    return null;
  }
}
