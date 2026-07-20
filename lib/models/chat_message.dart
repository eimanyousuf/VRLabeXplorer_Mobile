enum ChatSender {
  user,
  assistant,
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.text,
    required this.sender,
    required this.createdAt,
    this.isError = false,
  });

  final String id;
  final String text;
  final ChatSender sender;
  final DateTime createdAt;
  final bool isError;

  bool get isUser => sender == ChatSender.user;
}