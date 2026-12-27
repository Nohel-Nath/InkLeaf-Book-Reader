import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:inkleaf/app/core/exceptions/annotation_failure.dart';
import 'package:inkleaf/app/data/datasource/remote/annotation/annotation_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/annotation_entity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AnnotationRemoteDataSourceImpl implements AnnotationRemoteDataSource {
  final SupabaseClient _client;

  AnnotationRemoteDataSourceImpl(this._client);

  static const String _columns =
      'id, page, type, color, stroke_width, opacity, data, created_at';

  /// All of the reader's marks in the book, in one request. (Supabase returns
  /// at most 1000 rows per request; a book with more marks than that would
  /// need paging with `range`.)
  @override
  Future<List<AnnotationEntity>> getAnnotations(String bookId) {
    return _guard('getAnnotations', () async {
      final userId = _requireUserId();
      final rows = await _client
          .from('annotations')
          .select(_columns)
          .eq('user_id', userId)
          .eq('book_id', bookId)
          .order('created_at');
      return rows.map(_toEntity).whereType<AnnotationEntity>().toList();
    });
  }

  @override
  Future<AnnotationEntity> addAnnotation({
    required String bookId,
    required AnnotationEntity annotation,
  }) {
    return _guard('addAnnotation', () async {
      final userId = _requireUserId();
      final row = await _client
          .from('annotations')
          .insert({
        'user_id': userId,
        'book_id': bookId,
        'page': annotation.page,
        'type': annotation.type.value,
        'color': annotation.color,
        'stroke_width': annotation.strokeWidth,
        'opacity': annotation.opacity,
        'data': _data(annotation),
      })
          .select(_columns)
          .single();
      final saved = _toEntity(row);
      if (saved == null) {
        throw const AnnotationFailure(AnnotationFailureType.unknown);
      }
      return saved;
    });
  }

  /// Deletes the mark and checks it is gone, like the bookmarks do: the
  /// database answers "nothing deleted" when a rule blocks the delete.
  @override
  Future<void> removeAnnotation(String id) {
    return _guard('removeAnnotation', () async {
      final userId = _requireUserId();
      final deleted = await _client
          .from('annotations')
          .delete()
          .eq('id', id)
          .eq('user_id', userId)
          .select('id')
          .maybeSingle();
      if (deleted != null) return;

      final stillThere = await _client
          .from('annotations')
          .select('id')
          .eq('id', id)
          .maybeSingle();
      if (stillThere != null) {
        throw const AnnotationFailure(AnnotationFailureType.notAllowed);
      }
    });
  }

  /// The `data` column for [a], in the shape the SRS gives for its type.
  Map<String, dynamic> _data(AnnotationEntity a) {
    List<double> xy(InkPoint p) => [p.x, p.y];
    switch (a.type) {
      case AnnotationType.highlight:
      case AnnotationType.underline:
      case AnnotationType.strike:
        return {
          'rects': [
            for (var i = 0; i + 1 < a.points.length; i += 2)
              [
                math.min(a.points[i].x, a.points[i + 1].x),
                math.min(a.points[i].y, a.points[i + 1].y),
                math.max(a.points[i].x, a.points[i + 1].x),
                math.max(a.points[i].y, a.points[i + 1].y),
              ],
          ],
          'text': a.text ?? '',
        };
      case AnnotationType.pen:
      case AnnotationType.marker:
        return {
          'points': [for (final p in a.points) xy(p)],
        };
      case AnnotationType.line:
      case AnnotationType.arrow:
        return {'start': xy(a.points.first), 'end': xy(a.points.last)};
      case AnnotationType.rect:
      case AnnotationType.circle:
        final first = a.points.first;
        final last = a.points.last;
        return {
          'bounds': [
            math.min(first.x, last.x),
            math.min(first.y, last.y),
            math.max(first.x, last.x),
            math.max(first.y, last.y),
          ],
        };
      case AnnotationType.note:
      case AnnotationType.textbox:
        return {'pos': xy(a.points.first), 'text': a.text ?? ''};
    }
  }

  /// A row as an entity, or null for a type this version does not draw yet
  /// (or a row that cannot be read), so one odd row never hides the others.
  AnnotationEntity? _toEntity(Map<String, dynamic> row) {
    try {
      final type = AnnotationType.fromValue(row['type'] as String?);
      if (type == null) return null;
      final data = (row['data'] as Map).cast<String, dynamic>();

      InkPoint point(Object? value) {
        final pair = value as List;
        return InkPoint(
          (pair[0] as num).toDouble(),
          (pair[1] as num).toDouble(),
        );
      }

      final List<InkPoint> points;
      String? text;
      if (type == AnnotationType.pen || type == AnnotationType.marker) {
        points = [for (final p in data['points'] as List) point(p)];
      } else if (type == AnnotationType.line || type == AnnotationType.arrow) {
        points = [point(data['start']), point(data['end'])];
      } else if (type == AnnotationType.rect ||
          type == AnnotationType.circle) {
        final b = (data['bounds'] as List)
            .map((value) => (value as num).toDouble())
            .toList();
        points = [InkPoint(b[0], b[1]), InkPoint(b[2], b[3])];
      } else if (type == AnnotationType.highlight ||
          type == AnnotationType.underline ||
          type == AnnotationType.strike) {
        final rects = <InkPoint>[];
        for (final rect in data['rects'] as List) {
          final b = (rect as List).map((v) => (v as num).toDouble()).toList();
          rects
            ..add(InkPoint(b[0], b[1]))
            ..add(InkPoint(b[2], b[3]));
        }
        points = rects;
        text = data['text'] as String?;
      } else {
        points = [point(data['pos'])];
        text = data['text'] as String?;
      }
      if (points.isEmpty) return null;

      return AnnotationEntity(
        id: row['id'] as String,
        page: (row['page'] as num).toInt(),
        type: type,
        color: (row['color'] as num).toInt(),
        strokeWidth: (row['stroke_width'] as num).toDouble(),
        opacity: (row['opacity'] as num).toDouble(),
        points: points,
        text: text,
        createdAt: DateTime.tryParse('${row['created_at']}')?.toLocal(),
      );
    } catch (error) {
      debugPrint('[Annotations] skipped an unreadable row: $error');
      return null;
    }
  }

  String _requireUserId() {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AnnotationFailure(AnnotationFailureType.notSignedIn);
    }
    return user.id;
  }

  /// Runs [run] and turns Supabase and network errors into
  /// [AnnotationFailure], logging what really happened.
  Future<T> _guard<T>(String action, Future<T> Function() run) async {
    debugPrint('[Annotations] $action: start');
    final watch = Stopwatch()..start();
    try {
      final result = await run();
      debugPrint('[Annotations] $action: ok in ${watch.elapsedMilliseconds} ms');
      return result;
    } on AnnotationFailure catch (e) {
      debugPrint('[Annotations] $action: failed with ${e.type}');
      rethrow;
    } on PostgrestException catch (e) {
      debugPrint(
        '[Annotations] $action: PostgrestException after '
            '${watch.elapsedMilliseconds} ms code=${e.code} message=${e.message} '
            'details=${e.details}',
      );
      // 23514 is "check violation": the mark broke a rule of the table.
      if (e.code == '23514') {
        throw const AnnotationFailure(AnnotationFailureType.invalid);
      }
      // 42501 is "insufficient privilege": a database rule said no.
      if (e.code == '42501') {
        throw const AnnotationFailure(AnnotationFailureType.notAllowed);
      }
      final status = int.tryParse(e.code ?? '');
      throw AnnotationFailure(
        status != null && status >= 500
            ? AnnotationFailureType.serverError
            : AnnotationFailureType.unknown,
      );
    } on SocketException catch (e) {
      debugPrint('[Annotations] $action: SocketException ${e.message}');
      throw const AnnotationFailure(AnnotationFailureType.network);
    } on TimeoutException {
      debugPrint('[Annotations] $action: timed out');
      throw const AnnotationFailure(AnnotationFailureType.network);
    } on Exception catch (e, st) {
      debugPrint('[Annotations] $action: unexpected ${e.runtimeType}: $e\n$st');
      final text = e.toString();
      final isConnectionProblem = text.contains('ClientException') ||
          text.contains('SocketException') ||
          text.contains('Failed host lookup');
      throw AnnotationFailure(
        isConnectionProblem
            ? AnnotationFailureType.network
            : AnnotationFailureType.unknown,
      );
    }
  }
}