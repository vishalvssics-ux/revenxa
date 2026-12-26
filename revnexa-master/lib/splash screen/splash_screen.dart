import 'package:flutter/material.dart';

import '../Homepage.dart';
import '../services/api_service.dart';
import '../welcome screen/welcome_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await ApiService.instance.init();
    bool hasValidSession = false;

    if (ApiService.instance.isAuthenticated) {
      try {
        await ApiService.instance.getMe();
        hasValidSession = true;
      } catch (_) {
        await ApiService.instance.logout();
      }
    }

    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted || _navigated) return;
    _navigated = true;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) =>
            hasValidSession ? const HomePage() : const WelcomePage(),
      ),
    );
  }

  void _goToWelcome() {
    if (_navigated) return;
    _navigated = true;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const WelcomePage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF202626),
      body: SafeArea(
        child: Container(
          margin: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xFFF5FAF9),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Stack(
            children: [
              // CENTER CONTENT
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: 73,
                      width: 73,
                      decoration: BoxDecoration(
                        color: const Color(0xFF087F75),
                        borderRadius: BorderRadius.circular(19),
                      ),
                      child: const Icon(
                        Icons.verified_user,
                        color: Colors.white,
                        size: 37,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Revnexa',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Georgia',
                        color: Color(0xFF111817),
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'AI-Powered Review Trust',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF626D6B),
                      ),
                    ),
                  ],
                ),
              ),

              // BOTTOM CONTENT
              Positioned(
                left: 0,
                right: 0,
                bottom: 32,
                child: Column(
                  children: [
                    SizedBox(
                      width: 110,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: const LinearProgressIndicator(
                          minHeight: 4,
                          backgroundColor: Color(0xFFE1E8E6),
                          valueColor: AlwaysStoppedAnimation(
                            Color(0xFF087F75),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _goToWelcome,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.black,
                        side: const BorderSide(color: Color(0xFFD5DEDB)),
                        backgroundColor: const Color(0xFFF5FAF9),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 7,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Get Started',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(width: 9),
                          Icon(Icons.arrow_forward, size: 15),
                        ],
                      ),
                    ),
                    const SizedBox(height: 11),
                    const Text(
                      'NLP Review Verification • V1.0',
                      style: TextStyle(
                        fontSize: 10,
                        color: Color(0xFF424D4A),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
