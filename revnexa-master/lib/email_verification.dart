import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'confirmation.dart';
import 'login.dart';
import 'reset_password.dart';
import 'services/api_service.dart';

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
  String _devCode = '';
  bool isVerifying = false;
  bool isResending = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    _devCode = widget.verificationCode;
    remainingSeconds = widget.initialExpiresInSeconds > 0
        ? widget.initialExpiresInSeconds
        : 300;
    startTimer(remainingSeconds);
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

  void _fillCode(String code) {
    if (code.length != 6) return;
    for (int i = 0; i < 6; i++) {
      controllers[i].text = code[i];
    }
    focusNodes.last.requestFocus();
    setState(() => errorMessage = null);
  }

  Future<void> _verify() async {
    FocusScope.of(context).unfocus();

    if (remainingSeconds == 0) {
      setState(() => errorMessage = 'Verification code expired. Resend code.');
      return;
    }

    final code = enteredCode;
    if (code.length != 6) {
      setState(
        () => errorMessage = 'Please enter the 6-digit verification code.',
      );
      return;
    }

    setState(() {
      isVerifying = true;
      errorMessage = null;
    });

    try {
      if (widget.isPasswordReset) {
        await ApiService.instance.verifyResetCode(
          email: widget.email,
          code: code,
        );
        timer?.cancel();
        if (!mounted) return;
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
        await ApiService.instance.verifyEmail(
          email: widget.email,
          code: code,
        );
        timer?.cancel();
        if (!mounted) return;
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
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => errorMessage = 'Verification failed. Please try again.');
    } finally {
      if (mounted) setState(() => isVerifying = false);
    }
  }

  Future<void> _resendCode() async {
    if (isResending) return;
    setState(() {
      isResending = true;
      errorMessage = null;
    });

    try {
      final result = await ApiService.instance.resendCode(
        email: widget.email,
        purpose: widget.isPasswordReset ? 'reset' : 'verify',
      );
      if (!mounted) return;

      for (final c in controllers) {
        c.clear();
      }
      focusNodes.first.requestFocus();
      setState(() => _devCode = result.verificationCode ?? '');
      startTimer(result.expiresInSeconds);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => errorMessage = 'Could not resend code. Please try again.');
    } finally {
      if (mounted) setState(() => isResending = false);
    }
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
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'serif',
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
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'serif',
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Enter the 6-digit verification code sent to ${widget.email}.',
                      style:
                          const TextStyle(fontSize: 13, color: Colors.black87),
                    ),
                    const SizedBox(height: 16),

                    // Dev-mode OTP hint banner (since SMTP is not configured in backend)
                    if (_devCode.length == 6) ...[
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
                            Icon(Icons.info_outline, color: teal, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Dev mode code: $_devCode',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: teal,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => _fillCode(_devCode),
                              style: TextButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text('Auto-fill'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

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
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                errorMessage!,
                                style: const TextStyle(
                                  fontSize: 13,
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
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),

                    // SIX DIGIT INPUT BOXES
                    Row(
                      children: List.generate(6, (index) {
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: index < 5 ? 6 : 0),
                            child: SizedBox(
                              height: 48,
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
                                  fontSize: 19,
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

                    const SizedBox(height: 12),

                    // TIMER AND RESEND CODE
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          remainingSeconds > 0
                              ? 'Code expires in $timerText'
                              : 'Code expired',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black87,
                          ),
                        ),
                        GestureDetector(
                          onTap: isResending ? null : _resendCode,
                          child: Text(
                            isResending ? 'Sending...' : 'Resend code',
                            style: TextStyle(
                              color: isResending ? Colors.grey : teal,
                              fontSize: 12,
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
                      height: 48,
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
                                  fontSize: 14,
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
                    const Text('Wrong email? ', style: TextStyle(fontSize: 13)),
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
                          fontSize: 13,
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
