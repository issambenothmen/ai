enum ChatSender { user, bot }

class ChatMessage {
  final String text;
  final ChatSender sender;
  final DateTime time;

  ChatMessage({
    required this.text,
    required this.sender,
    DateTime? time,
  }) : time = time ?? DateTime.now();
}
