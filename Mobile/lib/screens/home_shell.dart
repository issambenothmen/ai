import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'tasks/tasks_screen.dart';
import 'ai/ai_decisions_screen.dart';
import 'chatbot/chatbot_screen.dart';
import 'video_tuto_screen.dart';
import '../providers/auth_provider.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _accent = Color(0xFFA855F7);

  int _index = 0;

  @override
  Widget build(BuildContext context) {
    // ignore: unused_local_variable
    final auth = context.watch<AuthProvider>();

    // ✅ زدت صفحة الفيديو هنا
    final pages = const [
      TasksScreen(),
      AiDecisionsScreen(),
      ChatBotScreen(),
      VideoTutoScreen(), // 🎬
      _SettingsScreen(),
    ];

    String title;
    switch (_index) {
      case 0:
        title = 'Tasks';
        break;
      case 1:
        title = 'AI Actions';
        break;
      case 2:
        title = 'ChatBot';
        break;
      case 3:
        title = 'Video';
        break;
      default:
        title = 'Settings';
    }

    return Scaffold(
      backgroundColor: Colors.black,

      // ✅ AppBar فيه Hero
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            Hero(
              tag: 'logoHero',
              child: ClipOval(
                child: Image.asset(
                  'assets/images/logo.png',
                  width: 34,
                  height: 34,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(title),
          ],
        ),
      ),

      // ✅ Animation
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 1450),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, anim) {
          final fade = FadeTransition(opacity: anim, child: child);
          final slide = SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.16),
              end: Offset.zero,
            ).animate(anim),
            child: fade,
          );
          return slide;
        },
        child: KeyedSubtree(
          key: ValueKey<int>(_index),
          child: pages[_index],
        ),
      ),

      // ✅ Bottom menu فيه Video
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const Color(0xFF0F0F0F),
        type: BottomNavigationBarType.fixed,
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        selectedItemColor: _accent,
        unselectedItemColor: Colors.white70,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.checklist),
            label: 'Tasks',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.smart_toy_outlined),
            label: 'AI',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            label: 'Chat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.play_circle_outline), // 🎬
            label: 'Video',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class _SettingsScreen extends StatelessWidget {
  const _SettingsScreen();

  static const _accent = Color(0xFFA855F7);

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: Colors.black,
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            Text(
              auth.isAuthed ? 'Logged in ✅' : 'Not logged in ❌',
              style: const TextStyle(color: Colors.white70, fontSize: 16),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _accent,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: _accent.withOpacity(0.4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: auth.isAuthed
                    ? () async {
                        await context.read<AuthProvider>().logout();
                        if (context.mounted) {
                          Navigator.pushNamedAndRemoveUntil(
                            context,
                            '/login',
                            (_) => false,
                          );
                        }
                      }
                    : null,
                icon: const Icon(Icons.logout),
                label: const Text(
                  'Logout',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
