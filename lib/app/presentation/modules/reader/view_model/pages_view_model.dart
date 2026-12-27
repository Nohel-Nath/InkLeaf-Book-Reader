import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/use_case/remove_bookmark_use_case.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/bookmark_entry.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/contents_entry.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/pages_tab.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/printed_contents_reader.dart';
import 'package:inkleaf/app/utils/bookmark_failure_message.dart';

class PagesViewModel extends ViewModel {
  /// The tab showing now.
  late final MutableState<PagesTab> tab =
      createMutableState<PagesTab>(initialValue: PagesTab.pages);

  /// The book's contents list. Null while it is being read from the PDF, and
  /// empty when the PDF has none.
  late final MutableState<List<ContentsEntry>?> contents =
      createMutableState<List<ContentsEntry>?>(initialValue: null);

  final RemoveBookmarkUseCase _removeBookmark = getIt<RemoveBookmarkUseCase>();

  /// The reader's bookmarks in this book, the one made last first. Starts as the ones the
  /// Reader had when it opened this screen.
  late final MutableState<List<BookmarkEntry>> bookmarks =
      createMutableState<List<BookmarkEntry>>(initialValue: const []);

  void selectTab(PagesTab value) => tab.value = value;

  void setBookmarks(List<BookmarkEntry> value) => bookmarks.value = value;

  /// Takes [entry] off the reader's bookmarks. Returns a message to show when
  /// it fails, or null.
  Future<String?> removeBookmark(BookmarkEntry entry) async {
    final result = await _removeBookmark(entry.id);
    if (result case Error(:final error)) {
      debugPrint('[Pages] could not remove the bookmark on page '
          '${entry.page}: $error');
      return bookmarkErrorMessage(error);
    }
    bookmarks.value = [
      for (final bookmark in bookmarks.value)
        if (bookmark.id != entry.id) bookmark,
    ];
    debugPrint('[Pages] bookmark on page ${entry.page} removed');
    return null;
  }

  /// Reads the contents list (the PDF's outline) from [filePath]. The section
  /// the reader is in, [currentPage], is marked.
  Future<void> loadContents({
    required String filePath,
    required int pageCount,
    required int currentPage,
  }) async {
    try {
      var nodeCount = 0;
      var withoutPage = 0;
      // The same file the Reader has open shares one loaded document, so this
      // does not load the PDF again.
      final outline = await PdfDocumentRefFile(filePath)
          .resolveListenable()
          .useDocument((document) => document.loadOutline());
      final lines = <({String title, int page, int depth})>[];
      void walk(List<PdfOutlineNode> nodes, int depth) {
        for (final node in nodes) {
          nodeCount++;
          final title = node.title.trim();
          final dest = node.dest;
          if (dest == null) withoutPage++;
          // A line without a page to go to cannot be opened, so it is left
          // out, but its sections still count.
          if (title.isNotEmpty && dest != null) {
            lines.add(
              (
                title: title,
                page: dest.pageNumber.clamp(1, pageCount).toInt(),
                depth: depth,
              ),
            );
          }
          walk(node.children, depth + 1);
        }
      }

      debugPrint('[Pages] outline: '
          '${outline == null ? 'document not available' : '${outline.length} top-level nodes'}');
      walk(outline ?? const [], 0);
      debugPrint('[Pages] outline nodes: $nodeCount in all, '
          '$withoutPage without a page, ${lines.length} kept');

      // A PDF with no built-in contents: read the printed "Contents" page
      // instead. A PDF that has an outline never gets here.
      if (lines.isEmpty) {
        final printed = await PdfDocumentRefFile(filePath)
            .resolveListenable()
            .useDocument(PrintedContentsReader.read);
        lines.addAll(printed ?? const []);
      }

      // The section being read is the last one that starts on or before the
      // current page.
      var currentIndex = -1;
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].page <= currentPage) currentIndex = i;
      }

      contents.value = [
        for (var i = 0; i < lines.length; i++)
          ContentsEntry(
            title: lines[i].title,
            page: lines[i].page,
            isSubsection: lines[i].depth > 0,
            isCurrent: i == currentIndex,
          ),
      ];
      debugPrint('[Pages] contents: ${lines.length} lines, '
          'current line ${currentIndex + 1}');
    } catch (error) {
      debugPrint('[Pages] could not read the contents: $error');
      contents.value = const [];
    }
  }
}
