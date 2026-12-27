import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// The phone's cache folder for downloaded books: `books/<book id>.pdf`.
/// Only PDF files live here (no progress, marks or other data).
class BookCacheService {
  Directory? _directory;

  Future<Directory> _booksDirectory() async {
    final existing = _directory;
    if (existing != null) return existing;
    final base = await getApplicationCacheDirectory();
    final directory = Directory('${base.path}${Platform.pathSeparator}books');
    await directory.create(recursive: true);
    return _directory = directory;
  }

  /// Where the finished PDF of [bookId] is (or will be) stored.
  Future<File> fileFor(String bookId) async {
    final directory = await _booksDirectory();
    return File('${directory.path}${Platform.pathSeparator}$bookId.pdf');
  }

  /// Where the cover picture of [bookId] (its first page) is kept.
  Future<File> coverFileFor(String bookId) async {
    final directory = await _booksDirectory();
    return File('${directory.path}${Platform.pathSeparator}$bookId.cover.png');
  }

  /// Where the PDF is written while it is still downloading. It is renamed to
  /// [fileFor] only when complete, so a half-finished file is never opened.
  Future<File> partFileFor(String bookId) async {
    final directory = await _booksDirectory();
    return File('${directory.path}${Platform.pathSeparator}$bookId.pdf.part');
  }

  /// Whether a usable copy is cached: it exists, is not empty and, when the
  /// expected size is known, has exactly that size.
  Future<bool> isCached(String bookId, {int? expectedSize}) async {
    final file = await fileFor(bookId);
    if (!await file.exists()) return false;
    final size = await file.length();
    if (size == 0) return false;
    return expectedSize == null || size == expectedSize;
  }

  /// Makes the file at [sourcePath] the cached copy of [bookId], so the
  /// Reader opens it without downloading. The source is moved (or copied and
  /// removed when a move is not possible). Returns false if it could not be
  /// done; the Reader then downloads the book as usual.
  Future<bool> adoptFile(String bookId, String sourcePath) async {
    try {
      final source = File(sourcePath);
      if (!await source.exists()) return false;
      final target = await fileFor(bookId);
      if (await target.exists()) await target.delete();
      try {
        await source.rename(target.path);
      } on FileSystemException {
        final part = await partFileFor(bookId);
        await source.copy(part.path);
        await part.rename(target.path);
        await source.delete();
      }
      return true;
    } on FileSystemException {
      return false;
    }
  }

  /// Removes every cached file, for when the account is deleted.
  Future<void> clear() async {
    try {
      final directory = await _booksDirectory();
      if (await directory.exists()) await directory.delete(recursive: true);
    } on FileSystemException {
      // Nothing more can be done; the system clears the cache eventually.
    }
    _directory = null;
  }

  /// Removes the cached copy and any unfinished download of [bookId].
  Future<void> delete(String bookId) async {
    final files = [
      await fileFor(bookId),
      await partFileFor(bookId),
      await coverFileFor(bookId),
    ];
    for (final file in files) {
      try {
        if (await file.exists()) await file.delete();
      } on FileSystemException {
        // Nothing more can be done; the system clears the cache eventually.
      }
    }
  }
}
