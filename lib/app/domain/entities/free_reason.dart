/// Why a classic book may be shared freely in Explore.
enum FreeReason {
  authorDied('author_died'),
  openLicence('open_licence'),
  permission('permission');

  /// The value stored in the `books.free_reason` column.
  final String value;

  const FreeReason(this.value);

  /// The reason stored as [value]. Anything unknown falls back to
  /// [permission], the most general one.
  static FreeReason fromValue(String? value) {
    return FreeReason.values.firstWhere(
      (reason) => reason.value == value,
      orElse: () => FreeReason.permission,
    );
  }
}
