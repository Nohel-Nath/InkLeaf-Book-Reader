/// How the books in My Library are ordered.
enum LibrarySort {
  recentlyRead('Recently read'),
  recentlyUploaded('Recently uploaded'),
  title('Title A to Z');

  final String label;

  const LibrarySort(this.label);
}
