import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';

import '../../models/chat_message.dart';
import '../../services/api_service.dart';
import '../../core/snack.dart';

class ChatBotScreen extends StatefulWidget {
  const ChatBotScreen({super.key});

  @override
  State<ChatBotScreen> createState() => _ChatBotScreenState();
}

class _ChatBotScreenState extends State<ChatBotScreen> {
  static const _accent = Color(0xFFA855F7);

  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final List<ChatMessage> _messages = <ChatMessage>[];
  bool _typing = false;

  late final ApiService _api;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _api = ApiService();
    if (_messages.isEmpty) {
      _messages.add(ChatMessage(
        text: "مرحبا 👋 أنا ChatBot متاعك. اسألني على التاسكات ولا أي حاجة.",
        sender: ChatSender.bot,
      ));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (!_scroll.hasClients) return;
    _scroll.animateTo(
      _scroll.position.maxScrollExtent + 120,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      Snack.err(context, "اكتب message قبل ما تبعث ✍️");
      return;
    }

    setState(() {
      _messages.add(ChatMessage(text: text, sender: ChatSender.user));
      _typing = true;
      _controller.clear();
    });

    await Future<void>.delayed(const Duration(milliseconds: 60));
    _scrollToBottom();

    try {
      final reply = await _api.chat(text);
      setState(() {
        _messages.add(ChatMessage(text: reply, sender: ChatSender.bot));
      });
    } catch (e) {
      setState(() {
        _messages.add(ChatMessage(
          text: "صار مشكل في ChatBot 🤖\n${e.toString()}",
          sender: ChatSender.bot,
        ));
      });
    } finally {
      setState(() => _typing = false);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      _scrollToBottom();
    }
  }

  Widget _bubble(ChatMessage m) {
    final isUser = m.sender == ChatSender.user;

    final bg = isUser ? _accent : const Color(0xFF1F1F1F);
    final fg = Colors.white;

    final border = isUser
        ? Border.all(color: const Color(0x22FFFFFF))
        : Border.all(color: const Color(0x33FFFFFF));

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: border,
          boxShadow: const [
            BoxShadow(
              blurRadius: 10,
              offset: Offset(0, 4),
              color: Color(0x22000000),
            ),
          ],
        ),
        child: Text(
          m.text,
          style: TextStyle(color: fg, height: 1.25),
        ),
      ),
    );
  }

  InputDecoration _chatInputDeco() {
    return InputDecoration(
      hintText: "اكتب سؤالك...",
      hintStyle: const TextStyle(color: Colors.white60),
      isDense: true,
      filled: true,
      fillColor: const Color(0xFF121212),
      enabledBorder: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(14)),
        borderSide: const BorderSide(color: Colors.white),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(14)),
        borderSide: const BorderSide(color: _accent, width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("ChatBot 🤖"),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'AI Decisions',
            onPressed: () => Navigator.pushNamed(context, '/ai'),
            icon: const Icon(Icons.auto_awesome),
            color: Colors.white,
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: () async {
              await context.read<AuthProvider>().logout();
              if (!context.mounted) return;
              Snack.ok(context, 'Logged out ✅');
              Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
            },
            icon: const Icon(Icons.logout),
            color: Colors.white,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length + (_typing ? 1 : 0),
              itemBuilder: (context, i) {
                if (_typing && i == _messages.length) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1F1F1F),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0x33FFFFFF)),
                      ),
                      child: const Text(
                        "AI يكتب...",
                        style: TextStyle(color: Colors.white70),
                      ),
                    ),
                  );
                }
                return _bubble(_messages[i]);
              },
            ),
          ),

          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              decoration: const BoxDecoration(
                color: Colors.black,
                boxShadow: [
                  BoxShadow(
                    blurRadius: 14,
                    offset: Offset(0, -2),
                    color: Color(0x22000000),
                  )
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      onSubmitted: (_) => _send(),
                      style: const TextStyle(color: Colors.white),
                      cursorColor: _accent,
                      decoration: _chatInputDeco(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: _typing ? null : _send,
                    style: FilledButton.styleFrom(
                      backgroundColor: _accent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    icon: const Icon(Icons.send),
                    label: const Text("Send"),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
