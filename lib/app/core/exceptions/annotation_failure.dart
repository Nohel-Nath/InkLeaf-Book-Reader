import 'package:smart_book_reader/smart_book_reader.dart';

enum AnnotationFailureType {
  notSignedIn,
  notAllowed,
  invalid,
  network,
  serverError,
  unknown,
}

/// A problem loading, saving or removing a mark, already classified so the
/// presentation layer can pick a clear message without knowing about Supabase
/// or the network.
class AnnotationFailure extends BaseException {
  final AnnotationFailureType type;

  const AnnotationFailure(this.type, {super.title, super.message});

  @override
  String toString() => 'AnnotationFailure: $type ${message ?? ''}'.trim();
}