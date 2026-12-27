enum ChatRole {
  user('user'),
  assistant('assistant');

  /// The value stored in the `role` column.
  final String value;

  const ChatRole(this.value);

  static ChatRole fromValue(String? value) => ChatRole.values.firstWhere(
        (role) => role.value == value,
        orElse: () => ChatRole.assistant,
      );
}

/// One message in a chat.
class ChatMessageEntity {
  /// The database id, or empty for a message that was not saved.
  final String id;
  final ChatRole role;
  final String content;

  /// Pages the answer mentions, so they can be tapped to go there.
  final List<int> pageRefs;
  final DateTime createdAt;

  const ChatMessageEntity({
    required this.id,
    required this.role,
    required this.content,
    this.pageRefs = const [],
    required this.createdAt,
  });
}
