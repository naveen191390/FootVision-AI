
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  bool hidePassword = true;
  bool hideConfirmPassword = true;
  bool isLoading = false;

  static const Color green = Color(0xFF00E676);
  static const Color background = Color(0xFF06110D);
  static const Color card = Color(0xFF102019);

  // ==========================================
  // DISPOSE CONTROLLERS
  // ==========================================

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  // ==========================================
  // POPUP MESSAGE
  // ==========================================

  void showMessage(String message) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: green.withOpacity(0.3),
            ),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.sports_soccer,
                color: green,
              ),
              SizedBox(width: 10),
              Text(
                'FootVision AI',
                style: TextStyle(
                  color: green,
                  fontWeight: FontWeight.bold,
                  fontSize: 19,
                ),
              ),
            ],
          ),
          content: Text(
            message,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 15,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text(
                'OK',
                style: TextStyle(
                  color: green,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // ==========================================
  // REGISTER API
  // ==========================================

  Future<void> register() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    final confirmPassword = confirmPasswordController.text;

    // Empty field validation
    if (name.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) {
      showMessage('Please fill all fields.');
      return;
    }

    // Email validation
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
        .hasMatch(email)) {
      showMessage('Please enter a valid email address.');
      return;
    }

    // Password validation
    if (password.length < 6) {
      showMessage(
        'Password must contain at least 6 characters.',
      );
      return;
    }

    // Confirm password validation
    if (password != confirmPassword) {
      showMessage('Passwords do not match.');
      return;
    }

    if (isLoading) return;

    setState(() {
      isLoading = true;
    });

    try {
      final response = await http.post(
        Uri.parse('http://127.0.0.1:5000/api/register'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'name': name,
          'email': email,
          'password': password,
        }),
      );

      if (!mounted) return;

      final result = jsonDecode(response.body);

      setState(() {
        isLoading = false;
      });

      if (response.statusCode == 201) {
        showMessage(
          result['message'] ?? 'Account created successfully!',
        );
      } else {
        showMessage(
          result['message'] ?? 'Registration failed.',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      showMessage(
        'Cannot connect to server. Please check your backend.',
      );

      debugPrint('Registration error: $e');
    }
  }

  // ==========================================
  // INPUT DECORATION
  // ==========================================

  InputDecoration fieldDecoration(
    String hint,
    IconData icon,
  ) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: Colors.white38,
      ),
      prefixIcon: Icon(
        icon,
        color: green,
      ),
      filled: true,
      fillColor: card,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 19,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(
          color: Color(0xFF263D32),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(
          color: green,
          width: 1.5,
        ),
      ),
    );
  }

  Widget fieldLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  // ==========================================
  // BUILD UI
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: Stack(
        children: [
          // BACKGROUND GLOW
          Positioned(
            top: -120,
            right: -100,
            child: Container(
              height: 300,
              width: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: green.withOpacity(0.07),
              ),
            ),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 25,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 430,
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.stretch,
                    children: [
                      // BACK BUTTON
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          icon: const Icon(
                            Icons.arrow_back,
                            color: Colors.white70,
                          ),
                        ),
                      ),

                      const SizedBox(height: 5),

                      // LOGO
                      Center(
                        child: Container(
                          height: 90,
                          width: 90,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: card,
                            border: Border.all(
                              color: green.withOpacity(0.5),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: green.withOpacity(0.12),
                                blurRadius: 25,
                                spreadRadius: 3,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.sports_soccer,
                            color: green,
                            size: 50,
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      const Text(
                        'FOOTVISION AI',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 3,
                          color: Colors.white,
                        ),
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        'AI-POWERED FOOTBALL ANALYTICS',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: green,
                          fontSize: 10,
                          letterSpacing: 2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 35),

                      // REGISTER CARD
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: card.withOpacity(0.85),
                          borderRadius:
                              BorderRadius.circular(24),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.07),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Create Account',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 27,
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                            const SizedBox(height: 9),

                            const Text(
                              'Join FootVision AI and analyse the game.',
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 13,
                              ),
                            ),

                            const SizedBox(height: 28),

                            // FULL NAME
                            fieldLabel('Full Name'),
                            const SizedBox(height: 10),

                            TextField(
                              controller: nameController,
                              textCapitalization:
                                  TextCapitalization.words,
                              style: const TextStyle(
                                color: Colors.white,
                              ),
                              decoration: fieldDecoration(
                                'Enter your full name',
                                Icons.person_outline,
                              ),
                            ),

                            const SizedBox(height: 20),

                            // EMAIL
                            fieldLabel('Email Address'),
                            const SizedBox(height: 10),

                            TextField(
                              controller: emailController,
                              keyboardType:
                                  TextInputType.emailAddress,
                              style: const TextStyle(
                                color: Colors.white,
                              ),
                              decoration: fieldDecoration(
                                'Enter your email',
                                Icons.email_outlined,
                              ),
                            ),

                            const SizedBox(height: 20),

                            // PASSWORD
                            fieldLabel('Password'),
                            const SizedBox(height: 10),

                            TextField(
                              controller: passwordController,
                              obscureText: hidePassword,
                              style: const TextStyle(
                                color: Colors.white,
                              ),
                              decoration: fieldDecoration(
                                'Create a password',
                                Icons.lock_outline,
                              ).copyWith(
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    hidePassword
                                        ? Icons.visibility_off
                                        : Icons.visibility,
                                    color: Colors.white54,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      hidePassword =
                                          !hidePassword;
                                    });
                                  },
                                ),
                              ),
                            ),

                            const SizedBox(height: 20),

                            // CONFIRM PASSWORD
                            fieldLabel('Confirm Password'),
                            const SizedBox(height: 10),

                            TextField(
                              controller:
                                  confirmPasswordController,
                              obscureText: hideConfirmPassword,
                              style: const TextStyle(
                                color: Colors.white,
                              ),
                              decoration: fieldDecoration(
                                'Confirm your password',
                                Icons.lock_outline,
                              ).copyWith(
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    hideConfirmPassword
                                        ? Icons.visibility_off
                                        : Icons.visibility,
                                    color: Colors.white54,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      hideConfirmPassword =
                                          !hideConfirmPassword;
                                    });
                                  },
                                ),
                              ),
                            ),

                            const SizedBox(height: 30),

                            // CREATE ACCOUNT BUTTON
                            SizedBox(
                              height: 56,
                              child: ElevatedButton(
                                onPressed:
                                    isLoading ? null : register,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: green,
                                  disabledBackgroundColor:
                                      green.withOpacity(0.5),
                                  foregroundColor: Colors.black,
                                  elevation: 5,
                                  shadowColor:
                                      green.withOpacity(0.25),
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(15),
                                  ),
                                ),
                                child: isLoading
                                    ? const SizedBox(
                                        height: 23,
                                        width: 23,
                                        child:
                                            CircularProgressIndicator(
                                          color: Colors.black,
                                          strokeWidth: 2.5,
                                        ),
                                      )
                                    : const Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            'CREATE ACCOUNT',
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight:
                                                  FontWeight.bold,
                                              letterSpacing: 1,
                                            ),
                                          ),
                                          SizedBox(width: 10),
                                          Icon(Icons.arrow_forward),
                                        ],
                                      ),
                              ),
                            ),

                            const SizedBox(height: 22),

                            // LOGIN NAVIGATION
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.center,
                              children: [
                                const Flexible(
                                  child: Text(
                                    'Already have an account?',
                                    style: TextStyle(
                                      color: Colors.white54,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    Navigator.pushReplacement(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const LoginScreen(),
                                      ),
                                    );
                                  },
                                  child: const Text(
                                    'Login',
                                    style: TextStyle(
                                      color: green,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 25),

                      const Text(
                        'TRACK  •  ANALYSE  •  IMPROVE',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white30,
                          fontSize: 10,
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
