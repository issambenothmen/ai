import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'services/api_service.dart';
import 'providers/auth_provider.dart';
import 'providers/task_provider.dart';
import 'providers/ai_action_provider.dart';

import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/home_shell.dart';
import 'screens/ai/ai_decisions_screen.dart';
import 'screens/chatbot/chatbot_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final api = ApiService();

  // ✅ مهم: حمّل التوكن المحفوظ قبل ما يبدأ التطبيق
  await api.loadSavedToken();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider(api)),
        ChangeNotifierProvider<TaskProvider>(create: (_) => TaskProvider(api)),
        ChangeNotifierProvider<AiActionProvider>(create: (_) => AiActionProvider(api)),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Todo AI',
      theme: ThemeData(useMaterial3: true),
      routes: {
        '/login': (_) => const LoginScreen(),
        '/register': (_) => const RegisterScreen(),
        '/home': (_) => const HomeShell(),
        '/ai': (_) => const AiDecisionsScreen(),
        '/chat': (_) => const ChatBotScreen(),
      },

      // ✅ نخليوها دايماً Login باش نتأكد UI خدام
      home: const LoginScreen(),
    );
  }
}
