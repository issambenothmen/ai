import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../core/snack.dart';
import '../../core/ai_messages.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _u = TextEditingController();
  final _p = TextEditingController();
  String? _err;

  static const _accent = Color(0xFFA855F7);

  @override
  void dispose() {
    _u.dispose();
    _p.dispose();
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

  Future<void> _register() async {
    setState(() => _err = null);

    final auth = context.read<AuthProvider>();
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
    if (p.length < 8) {
      final msg = AiMessages.passwordTooShort();
      setState(() => _err = msg);
      Snack.err(context, msg);
      return;
    }

    try {
      await auth.register(u, p);
      if (!mounted) return;
      Snack.ok(context, AiMessages.registerOk(u));
      Navigator.pop(context);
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
      appBar: AppBar(
        title: const Text('Register'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'CREATE ACCOUNT',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.6,
                    ),
                  ),
                  const SizedBox(height: 22),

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
                    onSubmitted: (_) => auth.isLoading ? null : _register(),
                    decoration: _inputDeco('Password (min 8 chars)'),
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
                      onPressed: auth.isLoading ? null : _register,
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
                          : const Text('Create account'),
                    ),
                  ),

                  const SizedBox(height: 12),

                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(foregroundColor: Colors.white70),
                    child: const Text('Back to login'),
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
