import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'confirmation.dart';
import 'login.dart';
import 'providers/auth_provider.dart';
import 'reset_password.dart';

class EmailVerificationPage extends StatefulWidget {
  final String email;
  final String verificationCode;
  final int initialExpiresInSeconds;
  final bool isPasswordReset;
  final bool popOnSuccess;

  const EmailVerificationPage({
    super.key,
    required this.email,
    this.verificationCode = '',
    this.initialExpiresInSeconds = 300,
    this.isPasswordReset = false,
    this.popOnSuccess = false,
  });

  @override
  State<EmailVerificationPage> createState() => _EmailVerificationPageState();
}

class _EmailVerificationPageState extends State<EmailVerificationPage> {
  final List<TextEditingController> controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> focusNodes = List.generate(6, (_) => FocusNode());

  final Color teal = const Color(0xFF006D67);

  Timer? timer;
  late int remainingSeconds;
  bool isResending = false;
  String? localError;

  @override
  void initState() {
    super.initState();
    remainingSeconds = widget.initialExpiresInSeconds > 0
        ? widget.initialExpiresInSeconds
        : 300;
    startTimer(remainingSeconds);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthProvider>().clearError();
    });
  }

  void startTimer(int seconds) {
    timer?.cancel();
    setState(() {
      remainingSeconds = seconds;
    });

    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (remainingSeconds > 0) {
        setState(() => remainingSeconds--);
      } else {
        t.cancel();
      }
    });
  }

  String get timerText {
    final minutes = remainingSeconds ~/ 60;
    final seconds = remainingSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  String get enteredCode => controllers.map((c) => c.text.trim()).join();

  Future<void> _verify() async {
    FocusScope.of(context).unfocus();

    if (remainingSeconds == 0) {
      setState(() => localError = 'Verification code expired. Resend code.');
      return;
    }

    final code = enteredCode;
    if (code.length != 6) {
      setState(
        () => localError = 'Please enter the 6-digit verification code.',
      );
      return;
    }

    setState(() => localError = null);
    final auth = context.read<AuthProvider>();

    if (widget.isPasswordReset) {
      final ok = await auth.verifyResetCode(email: widget.email, code: code);
      if (!mounted || !ok) return;
      timer?.cancel();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ResetPasswordPage(
            email: widget.email,
            code: code,
          ),
        ),
      );
    } else {
      final ok = await auth.verifyEmail(email: widget.email, code: code);
      if (!mounted || !ok) return;
      timer?.cancel();
      if (widget.popOnSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Email verified successfully!')),
        );
        Navigator.pop(context, true);
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => const ConfirmationPage(
              mode: ConfirmationMode.emailVerified,
            ),
          ),
        );
      }
    }
  }

  Future<void> _resendCode() async {
    if (isResending) return;
    setState(() {
      isResending = true;
      localError = null;
    });

    final auth = context.read<AuthProvider>();
    final result = await auth.resendCode(
      email: widget.email,
      purpose: widget.isPasswordReset ? 'reset' : 'verify',
    );
    if (!mounted) return;

    setState(() => isResending = false);
    if (result == null) return;

    for (final c in controllers) {
      c.clear();
    }
    focusNodes.first.requestFocus();
    startTimer(result.expiresInSeconds);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.message)),
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    for (final c in controllers) {
      c.dispose();
    }
    for (final node in focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isVerifying = auth.isLoading;
    final errorMessage = localError ?? auth.errorMessage;

    final title =
        widget.isPasswordReset ? 'Verify Reset Code' : 'Email Verification';
    final heading =
        widget.isPasswordReset ? 'Enter reset code' : 'Verify your email';
    final buttonText =
        widget.isPasswordReset ? 'Continue to Reset Password' : 'Verify Email';

    return Scaffold(
      backgroundColor: const Color(0xFFF5FAF8),
      body: SafeArea(
        child: Column(
          children: [
            // APP BAR
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // CONTENT
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    Container(
                      height: 50,
                      width: 50,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDDF5F0),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        widget.isPasswordReset
                            ? Icons.lock_reset_outlined
                            : Icons.mark_email_unread_outlined,
                        color: teal,
                        size: 25,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      heading,
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Enter the 6-digit verification code sent to ${widget.email}.',
                      style: const TextStyle(
                        fontSize: 14.5,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Genuine Email OTP Info Banner
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE4F2EF),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFB4DDD5)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.mark_email_read_outlined,
                              color: teal, size: 19),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'OTP sent to ${widget.email}. Check your inbox or spam folder.',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                color: teal,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (errorMessage != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFDECEB),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFF5C2C0)),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline,
                              color: Color(0xFFC62828),
                              size: 19,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                errorMessage,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF7F1D1D),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    const Text(
                      'Verification Code',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // SIX DIGIT INPUT BOXES
                    Row(
                      children: List.generate(6, (index) {
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: index < 5 ? 6 : 0),
                            child: SizedBox(
                              height: 50,
                              child: TextField(
                                controller: controllers[index],
                                focusNode: focusNodes[index],
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                textAlign: TextAlign.center,
                                maxLength: 1,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                                decoration: InputDecoration(
                                  counterText: '',
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding: EdgeInsets.zero,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: Color(0xFFD5DDDA),
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: teal,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                                onChanged: (value) {
                                  if (value.isNotEmpty && index < 5) {
                                    focusNodes[index + 1].requestFocus();
                                  } else if (value.isEmpty && index > 0) {
                                    focusNodes[index - 1].requestFocus();
                                  }
                                },
                              ),
                            ),
                          ),
                        );
                      }),
                    ),

                    const SizedBox(height: 14),

                    // TIMER AND RESEND CODE
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          remainingSeconds > 0
                              ? 'Code expires in $timerText'
                              : 'Code expired',
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: Colors.black87,
                          ),
                        ),
                        GestureDetector(
                          onTap: isResending ? null : _resendCode,
                          child: Text(
                            isResending ? 'Sending...' : 'Resend code',
                            style: TextStyle(
                              color: isResending ? Colors.grey : teal,
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),

                    // VERIFY BUTTON
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: isVerifying ? null : _verify,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: teal,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        child: isVerifying
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                buttonText,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // BACK TO SIGN IN
            if (!widget.popOnSuccess)
              Padding(
                padding: const EdgeInsets.all(18),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    const Text(
                      'Wrong email? ',
                      style: TextStyle(fontSize: 14.5),
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (_) => const LoginPage()),
                          (_) => false,
                        );
                      },
                      child: Text(
                        'Back to sign in',
                        style: TextStyle(
                          color: teal,
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
