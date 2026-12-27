import 'dart:async';

import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/chat_failure.dart';
import 'package:inkleaf/app/core/model/page_text_loader.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/ask_book_request.dart';
import 'package:inkleaf/app/domain/entities/chat_message_entity.dart';
import 'package:inkleaf/app/domain/use_case/add_chat_message_use_case.dart';
import 'package:inkleaf/app/domain/use_case/ask_book_use_case.dart';
import 'package:inkleaf/app/domain/use_case/create_chat_thread_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_chat_messages_use_case.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/chat_context_builder.dart';
import 'package:inkleaf/app/utils/chat_failure_message.dart';

/// One chat about a book: its messages, sending a question, and the book's
/// text that the AI is given.
class ReaderChatViewModel extends ViewModel {
  final GetChatMessagesUseCase _getMessages = getIt<GetChatMessagesUseCase>();
  final CreateChatThreadUseCase _createThread =
      getIt<CreateChatThreadUseCase>();
  final AddChatMessageUseCase _addMessage = getIt<AddChatMessageUseCase>();
  final AskBookUseCase _askBook = getIt<AskBookUseCase>();

  late final MutableListState<ChatMessageEntity> messages =
      createMutableListState<ChatMessageEntity>(initialValue: []);

  late final MutableState<bool> isLoadingHistory =
      createMutableState<bool>(initialValue: false);

  late final MutableState<bool> isSending =
      createMutableState<bool>(initialValue: false);

  /// What is going on now ("Reading the book…", "Thinking…"), or empty.
  late final MutableState<String> progress =
      createMutableState<String>(initialValue: '');

  /// True when no page of the book has any text (a scanned book).
  late final MutableState<bool> hasNoText =
      createMutableState<bool>(initialValue: false);

  /// A message to show the reader. Set to null first so the same message can
  /// be shown twice.
  late final MutableState<String?> errorMessage =
      createMutableState<String?>(initialValue: null);

  late String _bookId;
  late int _pageCount;
  late int _currentPage;
  late PageTextLoader _loadPageText;
  String? _threadId;
  String? _quote;
  List<String>? _bookText;
  Future<void>? _preparing;
  bool _disposed = false;

  void attach({
    required String bookId,
    required int pageCount,
    required int currentPage,
    required PageTextLoader loadPageText,
    String? threadId,
    String? quote,
  }) {
    _bookId = bookId;
    _pageCount = pageCount;
    _currentPage = currentPage;
    _loadPageText = loadPageText;
    _threadId = threadId;
    _quote = (quote == null || quote.trim().isEmpty)
        ? null
        : (quote.length > 600 ? '${quote.substring(0, 600)}…' : quote.trim());
  }

  /// The text the reader selected, shown above the box until it is sent.
  String? get quote => _quote;

  /// Loads an old chat's messages and starts reading the book.
  Future<void> start() async {
    unawaited(prepareBook());
    final threadId = _threadId;
    if (threadId == null) return;
    isLoadingHistory.value = true;
    final result = await _getMessages(threadId);
    if (_disposed) return;
    isLoadingHistory.value = false;
    switch (result) {
      case Ok(:final value):
        messages.value = value;
      case Error(:final error):
        _fail(chatErrorMessage(error));
    }
  }

  /// Reads the text of every page once.
  Future<void> prepareBook() => _preparing ??= _readBook();

  Future<void> _readBook() async {
    progress.value = 'Reading the book…';
    final pages = <String>[];
    for (var page = 1; page <= _pageCount; page++) {
      try {
        pages.add(await _loadPageText(page));
      } catch (error) {
        debugPrint('[Chat] could not read page $page: $error');
        pages.add('');
      }
      if (_disposed) return;
    }
    _bookText = pages;
    hasNoText.value = pages.every((text) => text.trim().isEmpty);
    if (!isSending.value) progress.value = '';
  }

  /// Saves the question, asks the AI and saves its answer.
  Future<void> send(String text) async {
    final question = text.trim();
    if (question.isEmpty || isSending.value || hasNoText.value) return;
    isSending.value = true;
    try {
      // Know whether the book has any text before anything is saved, so a
      // book the AI cannot read never leaves a question with no answer.
      await prepareBook();
      if (_disposed) return;
      if (hasNoText.value) {
        _fail(chatErrorMessage(const ChatFailure(ChatFailureType.noText)));
        return;
      }

      final content =
          _quote == null ? question : 'About this text: “$_quote”\n\n$question';
      final threadId = await _ensureThread(question);
      if (threadId == null) return;

      final history = List<ChatMessageEntity>.of(messages.value);
      final saved = await _addMessage(
        threadId: threadId,
        role: ChatRole.user,
        content: content,
      );
      if (_disposed) return;
      switch (saved) {
        case Ok(:final value):
          messages.add(value);
        case Error(:final error):
          _fail(chatErrorMessage(error));
          return;
      }
      _quote = null;
      await _answer(threadId: threadId, question: content, history: history);
    } finally {
      _finish();
    }
  }

  /// Asks again for the last question, after a failure.
  Future<void> retry() async {
    final list = messages.value;
    final threadId = _threadId;
    if (isSending.value ||
        threadId == null ||
        list.isEmpty ||
        list.last.role != ChatRole.user) {
      return;
    }
    isSending.value = true;
    try {
      await _answer(
        threadId: threadId,
        question: list.last.content,
        history: list.sublist(0, list.length - 1),
      );
    } finally {
      _finish();
    }
  }

  Future<String?> _ensureThread(String firstQuestion) async {
    final existing = _threadId;
    if (existing != null) return existing;
    final result =
        await _createThread(bookId: _bookId, title: _titleFrom(firstQuestion));
    if (_disposed) return null;
    switch (result) {
      case Ok(:final value):
        return _threadId = value.id;
      case Error(:final error):
        _fail(chatErrorMessage(error));
        return null;
    }
  }

  Future<void> _answer({
    required String threadId,
    required String question,
    required List<ChatMessageEntity> history,
  }) async {
    await prepareBook();
    if (_disposed) return;
    if (hasNoText.value) {
      _fail(chatErrorMessage(const ChatFailure(ChatFailureType.noText)));
      return;
    }
    progress.value = 'Thinking…';

    final answer = await _askBook(
      AskBookRequest(
        bookId: _bookId,
        question: question,
        history: history,
        currentPage: _currentPage,
        pages: ChatContextBuilder.build(
          pageTexts: _bookText ?? const <String>[],
          currentPage: _currentPage,
          question: question,
        ),
      ),
    );
    if (_disposed) return;

    switch (answer) {
      case Ok(:final value):
        final refs = _pageRefs(value);
        final saved = await _addMessage(
          threadId: threadId,
          role: ChatRole.assistant,
          content: value,
          pageRefs: refs,
        );
        if (_disposed) return;
        switch (saved) {
          case Ok(value: final message):
            messages.add(message);
          case Error(:final error):
            // The answer is still shown, only not kept.
            messages.add(
              ChatMessageEntity(
                id: '',
                role: ChatRole.assistant,
                content: value,
                pageRefs: refs,
                createdAt: DateTime.now(),
              ),
            );
            _fail(chatErrorMessage(error));
        }
      case Error(:final error):
        debugPrint('[Chat] the AI could not answer: $error');
        _fail(chatErrorMessage(error));
    }
  }

  void _finish() {
    if (_disposed) return;
    isSending.value = false;
    progress.value = '';
  }

  void _fail(String message) {
    errorMessage.value = null;
    errorMessage.value = message;
  }

  /// Pages named in [answer] ("Page 32"), as far as the book goes.
  List<int> _pageRefs(String answer) {
    final refs = <int>{};
    for (final match in ChatContextBuilder.pageMention.allMatches(answer)) {
      final page = int.parse(match.group(1)!);
      if (page >= 1 && page <= _pageCount) refs.add(page);
      if (refs.length == 6) break;
    }
    return refs.toList()..sort();
  }

  /// A chat is named after its first question.
  static String _titleFrom(String question) {
    final oneLine = question.replaceAll(RegExp(r'\s+'), ' ').trim();
    return oneLine.length <= 50
        ? oneLine
        : '${oneLine.substring(0, 50).trimRight()}…';
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
