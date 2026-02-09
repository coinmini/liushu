class ChatMessage {
  final String id;
  final String? userText;
  final String? userAudioUrl;
  final String? answerText;
  final String? answerAudioUrl;
  final DateTime? createdAt;
  final bool isLoading;

  ChatMessage({
    required this.id,
    this.userText,
    this.userAudioUrl,
    this.answerText,
    this.answerAudioUrl,
    this.createdAt,
    this.isLoading = false,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] ?? json['msg_id'] ?? '',
      userText: json['user_text'],
      userAudioUrl: json['user_audio_url'],
      answerText: json['answer_text'],
      answerAudioUrl: json['answer_audio_url'],
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'])
          : null,
    );
  }

  ChatMessage copyWith({
    String? answerText,
    String? answerAudioUrl,
    bool? isLoading,
  }) {
    return ChatMessage(
      id: id,
      userText: userText,
      userAudioUrl: userAudioUrl,
      answerText: answerText ?? this.answerText,
      answerAudioUrl: answerAudioUrl ?? this.answerAudioUrl,
      createdAt: createdAt,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}
