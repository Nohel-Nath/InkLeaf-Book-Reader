/// The two tabs of Explore.
enum ExploreTab {
  classics(
    'Classic books',
    'Books whose copyright has ended, added by the InkLeaf team.',
  ),
  notes(
    "Readers' notes",
    'Notes and writing by readers, checked by our team before they go live.',
  );

  final String label;

  /// The line under the tabs.
  final String caption;

  const ExploreTab(this.label, this.caption);
}

/// How the items in Explore are ordered.
enum ExploreSort {
  newest('Newest'),
  mostRead('Most read');

  final String label;

  const ExploreSort(this.label);
}
