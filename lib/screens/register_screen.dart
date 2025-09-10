import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:http/http.dart' as http;

import 'package:flutter_application_1/services/consent_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // 60/30/10 palette
  static const Color _background = Color(0xFFFFFFFF);
  static const Color _neutral    = Color(0xFF333446);
  static const Color _accent     = Color(0xFF3674B5);

  final TextEditingController _emailController    = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FlutterSecureStorage _secureStorage       = const FlutterSecureStorage();
  bool isLoading = false;

  Future<String> _getOrCreateDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    String? id  = prefs.getString('deviceId');
    if (id == null) {
      id = const Uuid().v4();
      await prefs.setString('deviceId', id);
    }
    await ConsentService.setDeviceId(id);
    return id;
  }

  Future<void> _sendOtp() async {
    final email    = _emailController.text.trim();
    final password = _passwordController.text.trim();
    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Email and password required"))
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final response = await http.post(
        Uri.parse('https://sanchara-api1.sreecharandesu.in/api/auth/signup'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );
      setState(() => isLoading = false);

      final data = jsonDecode(response.body);
      if ((response.statusCode == 200 || response.statusCode == 201) && mounted) {
        Navigator.pushNamed(
          context,
          '/verifyOtp',
          arguments: {'email': email},
        );
      } else if (mounted) {
        final msg = data['error'] ?? data['message'] ?? 'Error sending OTP';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
      }
    } catch (e) {
      setState(() => isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Unexpected error: $e")));
      }
    }
  }

  Future<void> _continueAsGuest() async {
    setState(() => isLoading = true);

    try {
      final deviceId = await _getOrCreateDeviceId();
      final platform = kIsWeb
        ? 'web'
        : Platform.isAndroid
          ? 'android'
          : Platform.isIOS
            ? 'ios'
            : 'unknown';
      const appVersion = '1.0.0';

      final response = await http
        .post(
          Uri.parse('https://sanchara-api1.sreecharandesu.in/api/guest'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'deviceId': deviceId,
            'platform': platform,
            'appVersion': appVersion,
          }),
        )
        .timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);
      final visitId = data['data']?['visitId']?.toString();

      if (response.statusCode == 201 && data['success'] == true && visitId != null) {
        await _secureStorage.write(key: 'guestVisitId', value: visitId);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('isGuest', true);

        // Reset consent so dialog appears once
        await ConsentService.setConsentGiven(false);

        if (!mounted) return;
        Navigator.pushReplacementNamed(context, '/dashboard');
      } else if (mounted) {
        final msg = data['message'] ?? 'Guest access failed';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Unexpected error: $e")));
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      backgroundColor: const Color(0xFFF2F7FA),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: isMobile ? double.infinity : 500),
            child: Card(
              elevation: 6,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              color: _background,
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text(
                      "Create Account",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: _neutral,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Register to start logging your trips with TravelTrack.",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: _neutral),
                    ),
                    const SizedBox(height: 24),

                    // Email Field
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      style: const TextStyle(color: _neutral),
                      decoration: InputDecoration(
                        labelText: "Email",
                        labelStyle: const TextStyle(color: _neutral),
                        prefixIcon: const Icon(Icons.email, color: _neutral),
                        filled: true,
                        fillColor: _background,
                        enabledBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: _neutral),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: _accent),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Password Field
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      style: const TextStyle(color: _neutral),
                      decoration: InputDecoration(
                        labelText: "Password",
                        labelStyle: const TextStyle(color: _neutral),
                        prefixIcon: const Icon(Icons.lock, color: _neutral),
                        filled: true,
                        fillColor: _background,
                        enabledBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: _neutral),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: _accent),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Actions
                    if (isLoading)
                      const CircularProgressIndicator()
                    else
                      Column(
                        children: [
                          // Send OTP Button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _sendOtp,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _accent,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: const Text(
                                "Send OTP",
                                style: TextStyle(
                                  fontSize: 16,
                                  color: _background,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Continue as Guest Button
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _continueAsGuest,
                              icon: const Icon(Icons.explore, color: _neutral),
                              label: const Text("Continue as Guest"),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: _accent),
                                foregroundColor: _neutral,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                textStyle: const TextStyle(fontSize: 16),
                              ),
                            ),
                          ),
                        ],
                      ),

                    const SizedBox(height: 24),

                    // Login link
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          "Already have an account?",
                          style: TextStyle(color: _neutral),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pushNamed(context, '/login'),
                          style: TextButton.styleFrom(
                            foregroundColor: _neutral,
                            textStyle: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: const Text("Login"),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
