import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:inkleaf/app/core/exceptions/profile_failure.dart';
import 'package:inkleaf/app/data/datasource/remote/user_settings/user_settings_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/reading_mode.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class UserSettingsRemoteDataSourceImpl implements UserSettingsRemoteDataSource {
  final SupabaseClient _client;

  UserSettingsRemoteDataSourceImpl(this._client);

  /// A missing row means the reader never chose, so the default applies.
  @override
  Future<ReadingMode> getReadingMode() {
    return _guard('getReadingMode', () async {
      final userId = _requireUserId();
      final row = await _client
          .from('user_settings')
          .select('reading_mode')
          .eq('user_id', userId)
          .maybeSingle();
      return ReadingMode.fromValue(row?['reading_mode'] as String?);
    });
  }

  /// One row per reader: created the first time, updated after that.
  @override
  Future<void> setReadingMode(ReadingMode mode) {
    return _guard('setReadingMode', () async {
      final userId = _requireUserId();
      await _client.from('user_settings').upsert(
        {'user_id': userId, 'reading_mode': mode.value},
        onConflict: 'user_id',
      );
    });
  }

  String _requireUserId() {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const ProfileFailure(ProfileFailureType.notSignedIn);
    }
    return user.id;
  }

  /// Runs [run] and turns Supabase and network errors into [ProfileFailure],
  /// logging what really happened so a failure can be diagnosed in debug.
  Future<T> _guard<T>(String action, Future<T> Function() run) async {
    debugPrint('[Settings] $action: start');
    final watch = Stopwatch()..start();
    try {
      final result = await run();
      debugPrint('[Settings] $action: ok in ${watch.elapsedMilliseconds} ms');
      return result;
    } on ProfileFailure catch (e) {
      debugPrint('[Settings] $action: failed with ${e.type}');
      rethrow;
    } on PostgrestException catch (e) {
      debugPrint(
        '[Settings] $action: PostgrestException after '
            '${watch.elapsedMilliseconds} ms code=${e.code} message=${e.message} '
            'details=${e.details}',
      );
      final status = int.tryParse(e.code ?? '');
      throw ProfileFailure(
        status != null && status >= 500
            ? ProfileFailureType.serverError
            : ProfileFailureType.unknown,
      );
    } on SocketException catch (e) {
      debugPrint('[Settings] $action: SocketException ${e.message}');
      throw const ProfileFailure(ProfileFailureType.network);
    } on TimeoutException {
      debugPrint('[Settings] $action: timed out');
      throw const ProfileFailure(ProfileFailureType.network);
    } on Exception catch (e, st) {
      debugPrint('[Settings] $action: unexpected ${e.runtimeType}: $e\n$st');
      // A failed connection can surface as a ClientException from the http
      // package, which is not imported here, so recognise it by its text.
      final text = e.toString();
      final isConnectionProblem = text.contains('ClientException') ||
          text.contains('SocketException') ||
          text.contains('Failed host lookup');
      throw ProfileFailure(
        isConnectionProblem
            ? ProfileFailureType.network
            : ProfileFailureType.unknown,
      );
    }
  }
}