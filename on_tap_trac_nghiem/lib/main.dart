import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';
import 'services/quiz_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(QuizMasterApp(quizRepository: QuizRepository()));
}

class QuizMasterApp extends StatefulWidget {
  final QuizRepository quizRepository;
  final AuthService? authService;

  const QuizMasterApp({
    super.key,
    required this.quizRepository,
    this.authService,
  });

  @override
  State<QuizMasterApp> createState() => _QuizMasterAppState();
}

class _QuizMasterAppState extends State<QuizMasterApp> {
  late final AuthService auth = widget.authService ?? AuthService();
  UserSession? session;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QuizMaster',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3F51B5),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF8F9FC),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF8F9FC),
          foregroundColor: Color(0xFF0F172A),
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
        ),
      ),
      home: session == null
          ? LoginScreen(
              auth: auth,
              onLogin: (value) => setState(() => session = value),
            )
          : SessionScope(
              service: auth,
              session: session!,
              child: HomeScreen(
                quizRepository: widget.quizRepository,
                session: session!,
                onLogout: () => setState(() => session = null),
              ),
            ),
    );
  }
}
