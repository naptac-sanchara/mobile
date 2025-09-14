import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:Sanchara/screens/splash_screen.dart';
import 'package:Sanchara/screens/register_screen.dart';
import 'package:Sanchara/screens/verify_otp_screen.dart';
import 'package:Sanchara/screens/login_screen.dart';
import 'package:Sanchara/screens/trip_form_screen.dart';
import 'package:Sanchara/screens/settings_screen.dart';
import 'package:Sanchara/screens/companion_form_screen.dart';
import 'package:Sanchara/screens/companion_list_screen.dart';
import 'package:Sanchara/screens/trip_history_screen.dart';
import 'package:Sanchara/screens/dashboard_screen.dart';
//import 'package:flutter_application_1/screens/trip_map_screen.dart'; // ✅ Add this
import 'package:Sanchara/services/trip_service.dart'; // ✅ Already added

final GlobalKey<NavigatorState> navigatorKey =
    GlobalKey<NavigatorState>(); // ✅ Add this

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await TripService.instance.init();
  await TripService.instance.start(); // ✅ Start background tracking
  runApp(const TravelTrackApp());
}

class TravelTrackApp extends StatelessWidget {
  const TravelTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey, // ✅ Enable global navigation
      debugShowCheckedModeBanner: false,
      title: 'TravelTrack',
      theme: ThemeData(
        primaryColor: const Color(0xFF4A90E2),
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
      ),
      initialRoute: '/splash',
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/register': (context) => const RegisterScreen(),
        '/verifyOtp': (context) => const VerifyOTPScreen(),
        '/login': (context) => const LoginScreen(),
        '/tripForm': (context) =>const TripFormScreen(),
          
        '/settings': (context) => const SettingsScreen(),
        '/addCompanion': (context) => const CompanionFormScreen(),
        '/tripHistory': (context) => const TripHistoryScreen(),
        '/companions': (context) => const CompanionListScreen(),
        //'/tripMap': (context) => const TripMapScreen(), // ✅ Add this route
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/dashboard') {
          return MaterialPageRoute(
            builder: (_) {
              return FutureBuilder<Map<String, dynamic>>(
                future: _getDashboardParams(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Scaffold(
                      body: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final params = snapshot.data!;
                  return DashboardScreen(userName: params['userName']);
                },
              );
            },
          );
        }
        return null;
      },
    );
  }

  Future<Map<String, dynamic>> _getDashboardParams() async {
    final prefs = await SharedPreferences.getInstance();
    final showConsent = !(prefs.getBool('hasGivenConsent') ?? false);
    final userName = prefs.getString('userName') ?? 'User';
    return {'showConsent': showConsent, 'userName': userName};
  }
}
