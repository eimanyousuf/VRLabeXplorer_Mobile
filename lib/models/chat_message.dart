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

  bool get isUser {
    return sender == ChatSender.user;
  }

  bool get isAssistant {
    return sender == ChatSender.assistant;
  }

  bool get isEmpty {
    return text.trim().isEmpty;
  }

  String get role {
    return isUser ? 'user' : 'assistant';
  }

  ChatMessage copyWith({
    String? id,
    String? text,
    ChatSender? sender,
    DateTime? createdAt,
    bool? isError,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      text: text ?? this.text,
      sender: sender ?? this.sender,
      createdAt: createdAt ?? this.createdAt,
      isError: isError ?? this.isError,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'text': text,
      'sender': sender.name,
      'createdAt': createdAt.toIso8601String(),
      'isError': isError,
    };
  }

  factory ChatMessage.fromMap(
      Map<String, dynamic> data,
      ) {
    final senderValue =
    data['sender']?.toString().trim().toLowerCase();

    return ChatMessage(
      id: data['id']?.toString() ?? '',
      text: data['text']?.toString() ?? '',
      sender: senderValue == 'user'
          ? ChatSender.user
          : ChatSender.assistant,
      createdAt: _readDate(
        data['createdAt'],
      ),
      isError: _readBool(
        data['isError'],
      ),
    );
  }

  static DateTime _readDate(dynamic value) {
    if (value is DateTime) {
      return value;
    }

    if (value is String) {
      return DateTime.tryParse(value) ??
          DateTime.now();
    }

    return DateTime.now();
  }

  static bool _readBool(dynamic value) {
    if (value is bool) {
      return value;
    }

    if (value is String) {
      return value.trim().toLowerCase() == 'true';
    }

    if (value is num) {
      return value != 0;
    }

    return false;
  }
}