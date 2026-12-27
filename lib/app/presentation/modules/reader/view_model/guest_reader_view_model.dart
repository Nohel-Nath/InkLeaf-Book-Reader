import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/model/picked_document.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/page_request.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/page_zoom.dart';

/// The state of the Reader for a guest: a PDF opened with "Open with" by
/// someone who is not signed in.
///
/// It only knows the page, the page count and the zoom. It has no use cases:
/// nothing is loaded from or saved to Supabase, so progress, bookmarks,
/// marks and voice notes cannot exist here.
class GuestReaderViewModel extends ViewModel {
  final PickedDocument document;

  GuestReaderViewModel(this.document);

  /// The file name without ".pdf" and with underscores read as spaces.
  String get title {
    final name = document.name
        .replaceFirst(RegExp(r'\.pdf$', caseSensitive: false), '')
        .replaceAll('_', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return name.isEmpty ? 'PDF' : name;
  }

  String get subtitle => pageCount.value > 0 ? '${pageCount.value} pages' : '';

  /// The page the viewer is showing, starting at 1.
  late final MutableState<int> currentPage =
      createMutableState<int>(initialValue: 1);

  /// How many pages the PDF has (0 until the viewer has opened it).
  late final MutableState<int> pageCount =
      createMutableState<int>(initialValue: 0);

  /// The page the seekbar is being dragged to, or null when it is not.
  late final MutableState<int?> previewPage =
      createMutableState<int?>(initialValue: null);

  /// The last page the controls asked the viewer to show.
  late final MutableState<PageRequest?> pageRequest =
      createMutableState<PageRequest?>(initialValue: null);

  /// The zoom in percent.
  late final MutableState<int> zoom =
      createMutableState<int>(initialValue: PageZoom.turnPercent);

  /// True when the PDF could not be opened.
  late final MutableState<bool> failed =
      createMutableState<bool>(initialValue: false);

  void previousPage() => _turnTo(currentPage.value - 1, animated: true);

  void nextPage() => _turnTo(currentPage.value + 1, animated: true);

  /// The seekbar is being dragged to [page].
  void previewPageChanged(int page) {
    if (pageCount.value == 0) return;
    previewPage.value = page.clamp(1, pageCount.value).toInt();
  }

  /// The seekbar was let go at [page], or a page was chosen in Go to page.
  void goToPage(int page) {
    previewPage.value = null;
    _turnTo(page, animated: false);
  }

  void _turnTo(int page, {required bool animated}) {
    if (pageCount.value == 0) return;
    final target = page.clamp(1, pageCount.value).toInt();
    if (target == currentPage.value) return;
    pageRequest.value = PageRequest(target, animated: animated);
  }

  /// The page zoomed or reset itself (double tap, pinch, page turn).
  void setZoom(int percent) => zoom.value = percent;

  /// The Zoom button: 100%, 120%, ... 200%, then 100% again.
  void cycleZoom() => zoom.value = PageZoom.nextStep(zoom.value);

  /// The viewer opened the PDF.
  void onDocumentReady(int pages) => pageCount.value = pages;

  /// The viewer moved to another page.
  void onPageChanged(int? page) {
    if (page != null) currentPage.value = page;
  }

  /// The PDF is damaged or password protected.
  void onDocumentFailed() => failed.value = true;
}
