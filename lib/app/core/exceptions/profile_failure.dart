import 'package:smart_book_reader/smart_book_reader.dart';

enum ProfileFailureType {
  invalidName,
  invalidImage,
  imageTooLarge,
  notSignedIn,
  profileNotFound,
  network,
  serverError,
  unknown,
}

/// A problem reading or saving the user's profile, already classified so the
/// presentation layer can pick a clear message without knowing about Supabase.
class ProfileFailure extends BaseException {
  final ProfileFailureType type;

  const ProfileFailure(this.type, {super.title, super.message});

  @override
  String toString() => 'ProfileFailure: $type ${message ?? ''}'.trim();
}
