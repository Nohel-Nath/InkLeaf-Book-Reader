import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/services/book_cache_service.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/use_case/get_book_cover_use_case.dart';
import 'package:inkleaf/app/domain/use_case/has_book_cover_use_case.dart';
import 'package:inkleaf/app/domain/use_case/upload_book_cover_use_case.dart';

/// Real book covers: the first page of a book's PDF, kept as a small PNG
/// beside the PDF (`books/<book id>.cover.png`).
///
/// A cover is made once, when the book is added ([publish]): it is saved on
/// the server, so any reader who may see the book gets it without
/// downloading the book. [coverFor] finds a cover for the screens, from the
/// phone first, then the PDF if it is on the phone, then the server.
class BookCoverService {
  /// Wide enough for the biggest cover (92dp) on a 3x screen.
  static const double _renderWidth = 300;

  /// How long a book found to have no cover on the server is left alone
  /// before the server is asked again.
  static const Duration _missRetry = Duration(minutes: 2);

  final BookCacheService _cache;

  // One lookup per book at a time, however many cards ask for it.
  final Map<String, Future<File?>> _inflight = {};
  final Map<String, DateTime> _missedAt = {};

  // Books already looked at for a missing server cover, so each is checked
  // once per run of the app.
  final Set<String> _backfilled = {};

  BookCoverService(this._cache);

  /// The cover image of [bookId], or null if it has none yet.
  Future<File?> coverFor(String bookId) {
    return _inflight[bookId] ??= _load(bookId).whenComplete(() {
      _inflight.remove(bookId);
    });
  }

  /// Draws page 1 of the PDF at [pdfPath] as the cover of the new book
  /// [bookId], and saves it on the server. The book is already added, so a
  /// failure here is logged and otherwise ignored: the book simply keeps its
  /// generated cover.
  Future<void> publish(String bookId, String pdfPath) async {
    try {
      final bytes = await _renderFirstPage(pdfPath);
      if (bytes == null) return;
      await (await _cache.coverFileFor(bookId)).writeAsBytes(
        bytes,
        flush: true,
      );
      if (!getIt.isRegistered<UploadBookCoverUseCase>()) return;
      final result = await getIt<UploadBookCoverUseCase>()(bookId, bytes);
      if (result case Error(:final error)) {
        debugPrint('[Cover] could not save the cover of $bookId: $error');
      }
    } catch (error) {
      debugPrint('[Cover] could not publish the cover of $bookId: $error');
    }
  }

  /// For a book added before covers were saved on the server: when its PDF is
  /// on the phone (the reader just opened it), saves page 1 as its cover, but
  /// only if the server has none yet. Who may do it is decided by the database
  /// rules; when they refuse, this is logged and nothing else happens.
  Future<void> backfill(String bookId, String pdfPath) async {
    if (!_backfilled.add(bookId)) return;
    if (!getIt.isRegistered<HasBookCoverUseCase>()) return;
    try {
      final result = await getIt<HasBookCoverUseCase>()(bookId);
      // Not sure (offline, say): leave it, and look again next time.
      if (result is! Ok<bool>) {
        _backfilled.remove(bookId);
        return;
      }
      if (result.value) return;
      await publish(bookId, pdfPath);
    } catch (error) {
      _backfilled.remove(bookId);
      debugPrint('[Cover] could not check the cover of $bookId: $error');
    }
  }

  Future<File?> _load(String bookId) async {
    try {
      final target = await _cache.coverFileFor(bookId);
      if (await target.exists() && await target.length() > 0) return target;

      if (await _cache.isCached(bookId)) {
        final pdf = await _cache.fileFor(bookId);
        final bytes = await _renderFirstPage(pdf.path);
        if (bytes != null) {
          await target.writeAsBytes(bytes, flush: true);
          return target;
        }
      }

      final bytes = await _fromServer(bookId);
      if (bytes == null) return null;
      await target.writeAsBytes(bytes, flush: true);
      return target;
    } catch (error) {
      debugPrint('[Cover] no cover for $bookId: $error');
      return null;
    }
  }

  Future<Uint8List?> _fromServer(String bookId) async {
    if (!getIt.isRegistered<GetBookCoverUseCase>()) return null;
    final missed = _missedAt[bookId];
    if (missed != null && DateTime.now().difference(missed) < _missRetry) {
      return null;
    }
    final result = await getIt<GetBookCoverUseCase>()(bookId);
    final bytes = switch (result) {
      Ok(:final value) => value,
      Error() => null,
    };
    if (bytes == null || bytes.isEmpty) {
      _missedAt[bookId] = DateTime.now();
      return null;
    }
    _missedAt.remove(bookId);
    return bytes;
  }

  Future<Uint8List?> _renderFirstPage(String pdfPath) async {
    // The viewers do this themselves; opening a document directly needs it
    // first. It is safe to call more than once.
    await pdfrxFlutterInitialize();
    final document = await PdfDocument.openFile(pdfPath);
    try {
      if (document.pages.isEmpty) return null;
      final page = document.pages.first;
      final rendered = await page.render(
        fullWidth: _renderWidth,
        fullHeight: _renderWidth * page.height / page.width,
      );
      if (rendered == null) return null;
      final image = await rendered.createImage();
      rendered.dispose();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return data?.buffer.asUint8List();
    } finally {
      await document.dispose();
    }
  }
}
