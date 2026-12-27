/// The three tabs of the Pages screen.
enum PagesTab {
  pages('Pages'),
  contents('Contents'),
  bookmarks('Bookmarks');

  final String label;

  const PagesTab(this.label);
}
