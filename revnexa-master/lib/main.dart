import 'package:flutter/material.dart';

import 'Homepage.dart';
import 'login.dart';
import 'register.dart';
import 'splash screen/splash_screen.dart';
import 'welcome screen/welcome_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RevnexaApp());
}

class RevnexaApp extends StatelessWidget {
  const RevnexaApp({super.key});

  static const Color primaryTeal = Color(0xFF087F75);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Revnexa',
      theme: ThemeData(
        useMaterial3: true,
        primaryColor: primaryTeal,
        scaffoldBackgroundColor: const Color(0xFFF7FAF9),
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryTeal,
          primary: primaryTeal,
          surface: Colors.white,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFD5DDDA)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFD5DDDA)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: primaryTeal, width: 1.5),
          ),
        ),
      ),
      routes: {
        '/welcome': (_) => const WelcomePage(),
        '/login': (_) => const LoginPage(),
        '/register': (_) => const RegisterPage(),
        '/home': (_) => const HomePage(),
      },
      home: const SplashScreen(),
    );
  }
}
