import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../core/snack.dart';
import '../../core/ai_messages.dart';
import '../register_screen.dart'; // ✅ زِد هذي

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _u = TextEditingController();
  final _p = TextEditingController();
  String? _err;

  static const _accent = Color(0xFFA855F7);
  late final AnimationController _rotCtrl;

  @override
  void initState() {
    super.initState();
    _rotCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _u.dispose();
    _p.dispose();
    _rotCtrl.dispose();
    super.dispose();
  }

  InputDecoration _inputDeco(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70),
      enabledBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.white),
        borderRadius: BorderRadius.circular(10),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: _accent, width: 2),
        borderRadius: BorderRadius.circular(10),
      ),
    );
  }

  Future<void> _login() async {
    setState(() => _err = null);

    final u = _u.text.trim();
    final p = _p.text.trim();

    if (u.isEmpty) {
      final msg = AiMessages.requiredField('username');
      setState(() => _err = msg);
      Snack.err(context, msg);
      return;
    }
    if (p.isEmpty) {
      final msg = AiMessages.requiredField('password');
      setState(() => _err = msg);
      Snack.err(context, msg);
      return;
    }

    final auth = context.read<AuthProvider>();

    try {
      await auth.login(u, p);
      if (!mounted) return;

      Snack.ok(context, 'Welcome 👋');
      Navigator.pushReplacementNamed(context, '/home');
    } catch (e) {
      final msg = AiMessages.friendlyError(e);
      if (!mounted) return;

      setState(() => _err = msg);
      Snack.err(context, msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Hero(
                    tag: 'logoHero',
                    child: AnimatedBuilder(
                      animation: _rotCtrl,
                      builder: (_, child) {
                        return Transform.rotate(
                          angle: _rotCtrl.value * 2 * math.pi,
                          child: child,
                        );
                      },
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF111111),
                          boxShadow: [
                            BoxShadow(
                              color: _accent.withOpacity(0.35),
                              blurRadius: 18,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/logo.png',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Center(
                              child: Icon(
                                Icons.image_not_supported,
                                color: Colors.white54,
                                size: 40,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  const Text(
                    'LOGIN',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                    ),
                  ),

                  const SizedBox(height: 24),

                  TextField(
                    controller: _u,
                    style: const TextStyle(color: Colors.white),
                    cursorColor: _accent,
                    textInputAction: TextInputAction.next,
                    decoration: _inputDeco('Username'),
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: _p,
                    obscureText: true,
                    style: const TextStyle(color: Colors.white),
                    cursorColor: _accent,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => auth.isLoading ? null : _login(),
                    decoration: _inputDeco('Password'),
                  ),

                  const SizedBox(height: 16),

                  if (_err != null) ...[
                    Text(
                      _err!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                    const SizedBox(height: 10),
                  ],

                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: auth.isLoading ? null : _login,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _accent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: auth.isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Login'),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ✅ رجّعت زر/لينك Create account
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const RegisterScreen()),
                      );
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white70,
                    ),
                    child: const Text('Create new account'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
