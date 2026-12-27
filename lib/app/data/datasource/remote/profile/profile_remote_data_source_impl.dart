import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:inkleaf/app/core/exceptions/profile_failure.dart';
import 'package:inkleaf/app/data/datasource/remote/profile/profile_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/profile_entity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  final SupabaseClient _client;

  ProfileRemoteDataSourceImpl(this._client);

  /// Private bucket holding one folder of images per user: {user id}/...
  static const String _avatarBucket = 'avatars';

  /// How long a link to a profile image stays valid.
  static const int _signedUrlSeconds = 24 * 60 * 60;

  @override
  Future<ProfileEntity> getProfile() {
    return _guard('getProfile', () async {
      final userId = _requireUserId();
      final row = await _client
          .from('profiles')
          .select('id, name, avatar_path')
          .eq('id', userId)
          .maybeSingle();
      return _toEntity(row);
    });
  }

  @override
  Future<ProfileEntity> updateName({required String name}) {
    return _guard('updateName', () async {
      final userId = _requireUserId();
      // select() makes Supabase return the saved row. If no row came back,
      // nothing was updated (the profile is missing), and that must not be
      // reported as a success.
      final row = await _client
          .from('profiles')
          .update({'name': name})
          .eq('id', userId)
          .select('id, name, avatar_path')
          .maybeSingle();
      return _toEntity(row);
    });
  }

  @override
  Future<ProfileEntity> updateAvatar({required Uint8List bytes}) {
    return _guard('updateAvatar', () async {
      final userId = _requireUserId();

      final current = await _client
          .from('profiles')
          .select('avatar_path')
          .eq('id', userId)
          .maybeSingle();
      if (current == null) {
        throw const ProfileFailure(ProfileFailureType.profileNotFound);
      }
      final oldPath = current['avatar_path'] as String?;

      // A new file name every time, so the new image is never mixed up with
      // a cached copy of the old one.
      final newPath =
          '$userId/avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await _client.storage.from(_avatarBucket).uploadBinary(
            newPath,
            bytes,
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );

      final Map<String, dynamic>? row;
      try {
        row = await _client
            .from('profiles')
            .update({'avatar_path': newPath})
            .eq('id', userId)
            .select('id, name, avatar_path')
            .maybeSingle();
      } catch (_) {
        await _removeQuietly(newPath);
        rethrow;
      }
      if (row == null) {
        await _removeQuietly(newPath);
        throw const ProfileFailure(ProfileFailureType.profileNotFound);
      }

      // The profile now points at the new file; the old one is just clutter.
      if (oldPath != null && oldPath != newPath) {
        await _removeQuietly(oldPath);
      }
      return _toEntity(row);
    });
  }

  String _requireUserId() {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const ProfileFailure(ProfileFailureType.notSignedIn);
    }
    return user.id;
  }

  Future<ProfileEntity> _toEntity(Map<String, dynamic>? row) async {
    if (row == null) {
      throw const ProfileFailure(ProfileFailureType.profileNotFound);
    }
    final avatarPath = row['avatar_path'] as String?;
    return ProfileEntity(
      id: row['id'] as String,
      name: row['name'] as String?,
      avatarUrl: avatarPath == null ? null : await _signedUrl(avatarPath),
    );
  }

  /// A missing image link must never stop the name and the rest of the
  /// profile from loading, so a failure here just means "no image".
  Future<String?> _signedUrl(String path) async {
    try {
      return await _client.storage
          .from(_avatarBucket)
          .createSignedUrl(path, _signedUrlSeconds);
    } catch (e) {
      debugPrint('[Profile] could not create an image link: $e');
      return null;
    }
  }

  Future<void> _removeQuietly(String path) async {
    try {
      await _client.storage.from(_avatarBucket).remove([path]);
    } catch (e) {
      debugPrint('[Profile] could not remove $path: $e');
    }
  }

  /// Runs [run] and turns Supabase and network errors into [ProfileFailure],
  /// logging what really happened so a failure can be diagnosed in debug.
  Future<T> _guard<T>(String action, Future<T> Function() run) async {
    debugPrint('[Profile] $action: start');
    final watch = Stopwatch()..start();
    try {
      final result = await run();
      debugPrint('[Profile] $action: ok in ${watch.elapsedMilliseconds} ms');
      return result;
    } on ProfileFailure catch (e) {
      debugPrint('[Profile] $action: failed with ${e.type}');
      rethrow;
    } on StorageException catch (e) {
      debugPrint(
        '[Profile] $action: StorageException after '
        '${watch.elapsedMilliseconds} ms status=${e.statusCode} '
        'error=${e.error} message=${e.message}',
      );
      final tooLarge = e.statusCode == '413' ||
          e.message.toLowerCase().contains('exceeded the maximum');
      throw ProfileFailure(
        tooLarge ? ProfileFailureType.imageTooLarge : ProfileFailureType.unknown,
      );
    } on PostgrestException catch (e) {
      debugPrint(
        '[Profile] $action: PostgrestException after '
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
      debugPrint('[Profile] $action: SocketException ${e.message}');
      throw const ProfileFailure(ProfileFailureType.network);
    } on TimeoutException {
      debugPrint('[Profile] $action: timed out');
      throw const ProfileFailure(ProfileFailureType.network);
    } on Exception catch (e, st) {
      debugPrint('[Profile] $action: unexpected ${e.runtimeType}: $e\n$st');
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
