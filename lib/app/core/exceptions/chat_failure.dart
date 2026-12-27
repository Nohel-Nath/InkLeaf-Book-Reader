import 'package:smart_book_reader/smart_book_reader.dart';

enum ChatFailureType {
  notSignedIn,
  notAllowed,
  invalid,
  noText,
  tooLarge,
  rateLimited,
  aiUnavailable,
  network,
  serverError,
  unknown,
}

/// A problem with a chat, already classified so the presentation layer can
/// pick a clear message without knowing about Supabase or the network.
class ChatFailure extends BaseException {
  final ChatFailureType type;

  const ChatFailure(this.type, {super.title, super.message});

  @override
  String toString() => 'ChatFailure: $type ${message ?? ''}'.trim();
}
