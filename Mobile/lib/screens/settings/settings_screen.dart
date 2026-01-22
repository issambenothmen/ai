import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../login_screen.dart';
import '../register_screen.dart';
import '../video_tuto_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _accent = Color(0xFFA855F7);

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // ===== USER STATUS =====
            ListTile(
              leading: const Icon(Icons.person_outline, color: Colors.white),
              title: Text(
                auth.isAuthed ? 'Logged in' : 'Not logged in',
                style: const TextStyle(color: Colors.white),
              ),
              subtitle: Text(
                auth.token != null ? 'Token موجود' : 'Token فارغ',
                style: const TextStyle(color: Colors.white70),
              ),
            ),

            const Divider(color: Color(0xFF222222)),

            // ===== VIDEO TUTORIAL (LIST TILE) =====
            ListTile(
              leading: const Icon(
                Icons.play_circle_outline,
                color: _accent,
              ),
              title: const Text(
                'Video tutorial',
                style: TextStyle(color: Colors.white),
              ),
              subtitle: const Text(
                'كيفاش تستعمل التطبيق',
                style: TextStyle(color: Colors.white70),
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const VideoTutoScreen(),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            // ===== VIDEO TUTORIAL (BUTTON) =====
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.play_circle_fill),
                label: const Text(
                  'Open video tutorial',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const VideoTutoScreen(),
                    ),
                  );
                },
              ),
            ),

            const Divider(color: Color(0xFF222222), height: 32),

            // ===== CREATE ACCOUNT =====
            ListTile(
              leading: const Icon(Icons.person_add_alt_1, color: Colors.white),
              title: const Text(
                'Create account',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const RegisterScreen(),
                  ),
                );
              },
            ),

            // ===== LOGOUT =====
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.redAccent),
              title: const Text(
                'Logout',
                style: TextStyle(color: Colors.white),
              ),
              onTap: auth.isAuthed
                  ? () async {
                      await context.read<AuthProvider>().logout();
                      if (!context.mounted) return;
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const LoginScreen(),
                        ),
                        (_) => false,
                      );
                    }
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
