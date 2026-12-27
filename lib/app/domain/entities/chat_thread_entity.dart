/// One saved conversation about a book.
class ChatThreadEntity {
  final String id;
  final String title;
  final DateTime updatedAt;

  const ChatThreadEntity({
    required this.id,
    required this.title,
    required this.updatedAt,
  });
}
