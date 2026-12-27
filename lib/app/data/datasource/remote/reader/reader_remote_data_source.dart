import 'package:inkleaf/app/domain/entities/reader_book.dart';

abstract class ReaderRemoteDataSource {
  Future<ReaderBook> getReadableBook(String id);

  /// A short-lived link for downloading the PDF at [filePath].
  Future<String> createSignedUrl(String filePath);
}