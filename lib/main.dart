import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/screens/companion_form_screen.dart';
import 'package:flutter_application_1/screens/companion_list_screen.dart';
import 'package:flutter_application_1/screens/dashboard_screen.dart';
import 'package:flutter_application_1/screens/login_screen.dart';
import 'package:flutter_application_1/screens/register_screen.dart';
import 'package:flutter_application_1/screens/settings_screen.dart';
import 'package:flutter_application_1/screens/splash_screen.dart';
import 'package:flutter_application_1/screens/trip_form_screen.dart';
import 'package:flutter_application_1/screens/trip_history_screen.dart';
import 'package:flutter_application_1/screens/verify_otp_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TravelTrackApp());
}

class TravelTrackApp extends StatelessWidget {
  const TravelTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'TravelTrack',
      theme: ThemeData(
        primaryColor: const Color(0xFF4A90E2),
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
      ),

      // Start at splash—its logic will decide where to go next
      initialRoute: '/splash',

      // Define all your named routes
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/register': (context) => const RegisterScreen(),
        '/verifyOtp': (context) => const VerifyOTPScreen(),
        '/login': (context) => const LoginScreen(),
        '/tripForm': (context) => const TripFormScreen(),
        '/settings': (context) => const SettingsScreen(),
        '/addCompanion': (context) => const CompanionFormScreen(),
        '/tripHistory': (context) => const TripHistoryScreen(),
        '/companions': (context) => const CompanionListScreen(),
      },

      // For dashboard we need to compute showConsent at navigation time
      onGenerateRoute: (settings) {
        if (settings.name == '/dashboard') {
          return MaterialPageRoute(builder: (_) {
            return FutureBuilder<bool>(
              future: _shouldShowConsent(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  // Still loading SharedPreferences
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }
                // Pass the flag into DashboardScreen
                return DashboardScreen(showConsent: snapshot.data!);
              },
            );
          });
        }
        return null; // fallback to routes table
      },
    );
  }

  /// Reads SharedPreferences to determine if we need to show consent.
  /// Returns true if consent has NOT yet been given.
  Future<bool> _shouldShowConsent() async {
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool('hasGivenConsent') ?? false);
  }
}
