import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'package:flutter_application_1/screens/register_screen.dart';
import 'package:flutter_application_1/screens/dashboard_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoController;
  late Animation<double> _logoAnimation;

  late AnimationController _textController;
  late Animation<Offset> _textSlide;

  late AnimationController _subtextController;
  late Animation<double> _subtextFade;

  @override
  void initState() {
    super.initState();

    _logoController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    _logoAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _logoController, curve: Curves.easeOut));

    _textController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    _textSlide = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _textController, curve: Curves.easeOut));

    _subtextController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    _subtextFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _subtextController, curve: Curves.easeIn),
    );

    _logoController.forward();
    _textController.forward();
    _subtextController.forward();

    Timer(const Duration(seconds: 3), () {
      _handleNavigation();
    });
  }

 Future<void> _handleNavigation() async {
  final prefs = await SharedPreferences.getInstance();
  final isGuest = prefs.getBool('isGuest') ?? false;
  final hasConsent = prefs.getBool('hasGivenConsent') ?? false;
  final isLoggedIn = prefs.getString('authToken') != null;

  final shouldShowDashboard = isGuest || isLoggedIn;

  if (shouldShowDashboard) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => DashboardScreen(showConsent: !hasConsent),
      ),
    );
  } else {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const RegisterScreen()),
    );
  }
}


  @override
  void dispose() {
    _logoController.dispose();
    _textController.dispose();
    _subtextController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      backgroundColor: const Color(0xFFF2F7FA),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ScaleTransition(
              scale: _logoAnimation,
              child: Icon(
                Icons.location_on,
                size: isMobile ? 100 : 140,
                color: const Color(0xFF3674B5),
              ),
            ),
            const SizedBox(height: 20),
            SlideTransition(
              position: _textSlide,
              child: Text(
                "SmartTrip Kerala",
                style: TextStyle(
                  fontSize: isMobile ? 28 : 40,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF002970),
                  letterSpacing: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 10),
            FadeTransition(
              opacity: _subtextFade,
              child: Text(
                "Powered by NATPAC, Government of Kerala",
                style: TextStyle(
                  fontSize: isMobile ? 14 : 16,
                  color: Colors.black54,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
