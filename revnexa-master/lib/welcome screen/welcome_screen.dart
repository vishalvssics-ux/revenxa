import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:revnexa_flutter_app/login.dart';

import '../models/models.dart';
import '../providers/review_provider.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  static const Color primaryTeal = Color(0xFF087F75);
  static const Color backgroundColor = Color(0xFFF5FAF9);

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ReviewProvider>().loadSamples();
    });
  }

  void _goToLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const LoginPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reviewProvider = context.watch<ReviewProvider>();
    final samples = reviewProvider.samples;

    return Scaffold(
      backgroundColor: const Color(0xFF202626),
      body: SafeArea(
        child: Container(
          margin: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: WelcomePage.backgroundColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              // HEADER
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 18,
                ),
                child: Row(
                  children: [
                    Container(
                      height: 30,
                      width: 30,
                      decoration: const BoxDecoration(
                        color: WelcomePage.primaryTeal,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.verified_user_outlined,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Revnexa',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: _goToLogin,
                      child: const Text(
                        'Skip',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.black87,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // API SAMPLES PREVIEW SECTION
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F5F3),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: const Color(0xFFD5DEDB),
                    ),
                  ),
                  child: _buildSamplesPreview(reviewProvider, samples),
                ),
              ),

              const SizedBox(height: 20),

              // WELCOME TEXT
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Spot fake reviews\nbefore you buy',
                      style: TextStyle(
                        fontSize: 24,
                        height: 1.15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF17201E),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Paste any product review to inspect AI '
                      'confidence scores and suspicious text patterns '
                      'in seconds.',
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: Color(0xFF515D59),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          height: 5,
                          width: 19,
                          decoration: BoxDecoration(
                            color: WelcomePage.primaryTeal,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          height: 5,
                          width: 5,
                          decoration: const BoxDecoration(
                            color: Color(0xFFB9C7C3),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          height: 5,
                          width: 5,
                          decoration: const BoxDecoration(
                            color: Color(0xFFB9C7C3),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // BOTTOM BUTTONS
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _goToLogin,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: WelcomePage.primaryTeal,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Get Started',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(width: 8),
                            Icon(
                              Icons.arrow_forward,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Already have an account?',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: Color(0xFF515D59),
                          ),
                        ),
                        TextButton(
                          onPressed: _goToLogin,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.only(left: 6),
                          ),
                          child: const Text(
                            'Sign in',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: WelcomePage.primaryTeal,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSamplesPreview(
    ReviewProvider provider,
    List<ReviewSampleModel> samples,
  ) {
    if (provider.isSamplesLoading && samples.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Center(
          child: CircularProgressIndicator(color: WelcomePage.primaryTeal),
        ),
      );
    }

    if (samples.isEmpty) {
      return Column(
        children: [
          const Icon(
            Icons.verified_user_outlined,
            size: 36,
            color: WelcomePage.primaryTeal,
          ),
          const SizedBox(height: 8),
          const Text(
            'Real-time NLP Review Analysis',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF17201E),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Sign in to scan product reviews and view live authenticity signals from the Revnexa API.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: Color(0xFF515D59),
            ),
          ),
        ],
      );
    }

    final previewSamples = samples.take(2).toList();
    return Column(
      children: List.generate(previewSamples.length, (index) {
        final sample = previewSamples[index];
        final isFlagged = sample.label.toLowerCase().contains('hype') ||
            sample.label.toLowerCase().contains('fake') ||
            sample.label.toLowerCase().contains('spam');
        final badgeBg =
            isFlagged ? const Color(0xFFFCE1DE) : const Color(0xFFDDF4EF);
        final badgeColor = isFlagged ? Colors.red : WelcomePage.primaryTeal;

        return Padding(
          padding: EdgeInsets.only(
            bottom: index < previewSamples.length - 1 ? 10 : 0,
          ),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: const Color(0xFFDCE3E1)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isFlagged
                                ? Icons.shield_outlined
                                : Icons.verified_user_outlined,
                            size: 13,
                            color: badgeColor,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            sample.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: badgeColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Text(
                      sample.category,
                      style: TextStyle(
                        fontSize: 12,
                        color: badgeColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '"${sample.reviewText}"',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: Color(0xFF343B39),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}
