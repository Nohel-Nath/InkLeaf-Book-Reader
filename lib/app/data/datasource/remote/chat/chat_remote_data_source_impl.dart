import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:inkleaf/app/core/exceptions/chat_failure.dart';
import 'package:inkleaf/app/data/datasource/remote/chat/chat_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/ask_book_request.dart';
import 'package:inkleaf/app/domain/entities/chat_message_entity.dart';
import 'package:inkleaf/app/domain/entities/chat_thread_entity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ChatRemoteDataSourceImpl implements ChatRemoteDataSource {
  final SupabaseClient _client;

  ChatRemoteDataSourceImpl(this._client);

  static const String _threadColumns = 'id, title, updated_at';
  static const String _messageColumns =
      'id, role, content, page_refs, created_at';

  @override
  Future<List<ChatThreadEntity>> getThreads(String bookId) {
    return _guard('getThreads', () async {
      final userId = _requireUserId();
      final rows = await _client
          .from('chat_threads')
          .select(_threadColumns)
          .eq('user_id', userId)
          .eq('book_id', bookId)
          .order('updated_at', ascending: false);
      return rows.map(_toThread).toList();
    });
  }

  @override
  Future<ChatThreadEntity> createThread({
    required String bookId,
    required String title,
  }) {
    return _guard('createThread', () async {
      final userId = _requireUserId();
      final row = await _client
          .from('chat_threads')
          .insert({'user_id': userId, 'book_id': bookId, 'title': title})
          .select(_threadColumns)
          .single();
      return _toThread(row);
    });
  }

  @override
  Future<void> deleteThread(String threadId) {
    return _guard('deleteThread', () async {
      final userId = _requireUserId();
      await _client
          .from('chat_threads')
          .delete()
          .eq('id', threadId)
          .eq('user_id', userId);
    });
  }

  @override
  Future<List<ChatMessageEntity>> getMessages(String threadId) {
    return _guard('getMessages', () async {
      _requireUserId();
      final rows = await _client
          .from('chat_messages')
          .select(_messageColumns)
          .eq('thread_id', threadId)
          // Oldest first: this package sorts newest first unless told
          // otherwise, which put an answer above its question.
          .order('created_at', ascending: true);
      return rows.map(_toMessage).toList();
    });
  }

  @override
  Future<ChatMessageEntity> addMessage({
    required String threadId,
    required ChatRole role,
    required String content,
    List<int> pageRefs = const [],
  }) {
    return _guard('addMessage', () async {
      _requireUserId();
      final row = await _client
          .from('chat_messages')
          .insert({
            'thread_id': threadId,
            'role': role.value,
            'content': content,
            'page_refs': pageRefs,
          })
          .select(_messageColumns)
          .single();
      // Brings the chat to the top of the list.
      await _client
          .from('chat_threads')
          .update({'updated_at': DateTime.now().toUtc().toIso8601String()})
          .eq('id', threadId);
      return _toMessage(row);
    });
  }

  @override
  Future<String> askBook(AskBookRequest request) {
    return _guard('askBook', () async {
      _requireUserId();
      final response = await _client.functions.invoke(
        'ai-chat',
        body: {
          'book_id': request.bookId,
          'question': request.question,
          'current_page': request.currentPage,
          'history': [
            for (final message in request.history)
              {'role': message.role.value, 'content': message.content},
          ],
          'pages': [
            for (final page in request.pages)
              {'page': page.page, 'text': page.text},
          ],
        },
      ).timeout(const Duration(seconds: 90));
      final data = response.data;
      final answer = data is Map ? data['answer'] : null;
      if (answer is! String || answer.trim().isEmpty) {
        throw const ChatFailure(ChatFailureType.unknown);
      }
      return answer.trim();
    });
  }

  ChatThreadEntity _toThread(Map<String, dynamic> row) => ChatThreadEntity(
        id: row['id'] as String,
        title: row['title'] as String,
        updatedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
      );

  ChatMessageEntity _toMessage(Map<String, dynamic> row) => ChatMessageEntity(
        id: row['id'] as String,
        role: ChatRole.fromValue(row['role'] as String?),
        content: row['content'] as String,
        pageRefs: [
          for (final page in (row['page_refs'] as List? ?? const []))
            (page as num).toInt(),
        ],
        createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
      );

  String _requireUserId() {
    final user = _client.auth.currentUser;
    if (user == null) throw const ChatFailure(ChatFailureType.notSignedIn);
    return user.id;
  }

  /// Maps the error the `ai-chat` function answers with to a [ChatFailure].
  ChatFailureType _fromFunction(int status, Object? code) {
    switch (code) {
      case 'not_signed_in':
        return ChatFailureType.notSignedIn;
      case 'not_allowed':
        return ChatFailureType.notAllowed;
      case 'no_text':
        return ChatFailureType.noText;
      case 'too_large':
        return ChatFailureType.tooLarge;
      case 'rate_limited':
        return ChatFailureType.rateLimited;
      case 'ai_unavailable':
        return ChatFailureType.aiUnavailable;
      case 'invalid':
        return ChatFailureType.invalid;
    }
    if (status == 401) return ChatFailureType.notSignedIn;
    if (status >= 500) return ChatFailureType.serverError;
    return ChatFailureType.unknown;
  }

  /// Runs [run] and turns Supabase and network errors into [ChatFailure],
  /// logging what really happened.
  Future<T> _guard<T>(String action, Future<T> Function() run) async {
    debugPrint('[Chat] $action: start');
    final watch = Stopwatch()..start();
    try {
      final result = await run();
      debugPrint('[Chat] $action: ok in ${watch.elapsedMilliseconds} ms');
      return result;
    } on ChatFailure catch (e) {
      debugPrint('[Chat] $action: failed with ${e.type}');
      rethrow;
    } on FunctionException catch (e) {
      final details = e.details;
      final code = details is Map ? details['error'] : null;
      debugPrint('[Chat] $action: function ${e.status} $code');
      throw ChatFailure(_fromFunction(e.status, code));
    } on PostgrestException catch (e) {
      debugPrint('[Chat] $action: PostgrestException code=${e.code} '
          'message=${e.message}');
      // 23514 is "check violation": the data broke a rule of the table.
      if (e.code == '23514') throw const ChatFailure(ChatFailureType.invalid);
      // 42501 is "insufficient privilege": a database rule said no.
      if (e.code == '42501') {
        throw const ChatFailure(ChatFailureType.notAllowed);
      }
      final status = int.tryParse(e.code ?? '');
      throw ChatFailure(
        status != null && status >= 500
            ? ChatFailureType.serverError
            : ChatFailureType.unknown,
      );
    } on SocketException catch (e) {
      debugPrint('[Chat] $action: SocketException ${e.message}');
      throw const ChatFailure(ChatFailureType.network);
    } on TimeoutException {
      debugPrint('[Chat] $action: timed out');
      throw const ChatFailure(ChatFailureType.network);
    } on Exception catch (e, st) {
      debugPrint('[Chat] $action: unexpected ${e.runtimeType}: $e\n$st');
      final text = e.toString();
      final isConnectionProblem = text.contains('ClientException') ||
          text.contains('SocketException') ||
          text.contains('Failed host lookup');
      throw ChatFailure(
        isConnectionProblem
            ? ChatFailureType.network
            : ChatFailureType.unknown,
      );
    }
  }
}
