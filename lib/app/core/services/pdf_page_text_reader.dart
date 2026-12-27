import 'package:pdfrx/pdfrx.dart';

/// Reads the text of one page of a PDF on the phone. The Reader has the same
/// file open, so this shares its loaded document.
class PdfPageTextReader {
  final PdfDocumentRefFile _ref;

  PdfPageTextReader(String filePath) : _ref = PdfDocumentRefFile(filePath);

  /// The text of [page], starting at 1; empty when the page has none.
  Future<String> read(int page) async {
    final text = await _ref.resolveListenable().useDocument((document) async {
      final raw = await document.pages[page - 1].loadText();
      return raw?.fullText ?? '';
    });
    return text ?? '';
  }
}
