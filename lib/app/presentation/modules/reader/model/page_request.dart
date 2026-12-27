/// A request, from the controls, to show another page.
///
/// Every request is a new object, so asking for the same page twice is still
/// seen as a new request.
class PageRequest {
  /// The page to show, starting at 1.
  final int page;

  /// True to turn to the page with the page-turn animation (the previous and
  /// next buttons). False to go straight to it (the seekbar).
  final bool animated;

  PageRequest(this.page, {required this.animated});
}
