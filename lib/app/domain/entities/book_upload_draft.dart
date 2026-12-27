/// What the reader entered to upload a book: the file on their device and
/// the title they gave it.
class BookUploadDraft {
  final String title;
  final String fileName;

  /// Where the PDF is on this device.
  final String filePath;
  final int fileSizeBytes;

  /// When true, the local file becomes the Reader's cached copy once the
  /// upload is done, so opening the book needs no download. The file is moved,
  /// so only set this for a private copy (for example one made by "Open with").
  final bool seedReaderCache;

  const BookUploadDraft({
    required this.title,
    required this.fileName,
    required this.filePath,
    required this.fileSizeBytes,
    this.seedReaderCache = false,
  });

  BookUploadDraft copyWith({String? title}) {
    return BookUploadDraft(
      title: title ?? this.title,
      fileName: fileName,
      filePath: filePath,
      fileSizeBytes: fileSizeBytes,
      seedReaderCache: seedReaderCache,
    );
  }
}
