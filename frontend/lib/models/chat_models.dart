class ChatMessageItem {
  final String role; // 'user' or 'assistant'
  final String text;
  final List<dynamic> citations;
  final String disclaimer;
  final String timestamp;

  ChatMessageItem({
    required this.role,
    required this.text,
    this.citations = const [],
    this.disclaimer = '',
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'role': role,
        'text': text,
        'citations': citations,
        'disclaimer': disclaimer,
        'timestamp': timestamp,
      };

  factory ChatMessageItem.fromJson(Map<String, dynamic> json) {
    return ChatMessageItem(
      role: json['role']?.toString() ?? 'user',
      text: json['text']?.toString() ?? '',
      citations: (json['citations'] as List<dynamic>?) ?? [],
      disclaimer: json['disclaimer']?.toString() ?? '',
      timestamp: json['timestamp']?.toString() ?? '',
    );
  }
}

class ChatSession {
  final String id;
  String title;
  String updatedAt;
  final List<ChatMessageItem> messages;

  ChatSession({
    required this.id,
    required this.title,
    required this.updatedAt,
    required this.messages,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'updatedAt': updatedAt,
        'messages': messages.map((m) => m.toJson()).toList(),
      };

  factory ChatSession.fromJson(Map<String, dynamic> json) {
    return ChatSession(
      id: json['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: json['title']?.toString() ?? 'New Legal Chat',
      updatedAt: json['updatedAt']?.toString() ?? '',
      messages: ((json['messages'] as List<dynamic>?) ?? [])
          .map((e) => ChatMessageItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}