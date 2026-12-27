class ProfileEntity {
  final String id;

  /// The name the user chose, or null until they set one.
  final String? name;

  /// A temporary link to the user's profile image, or null if they have not
  /// set one (or it could not be fetched).
  final String? avatarUrl;

  const ProfileEntity({
    required this.id,
    this.name,
    this.avatarUrl,
  });
}
