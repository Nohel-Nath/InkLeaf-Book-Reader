/// Gives the text of one page of a book. [page] starts at 1.
typedef PageTextLoader = Future<String> Function(int page);
