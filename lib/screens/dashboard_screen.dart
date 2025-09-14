import 'package:flutter/material.dart';
import 'package:Sanchara/services/permission_api.dart';
import 'package:Sanchara/services/consent_service.dart';
import 'package:Sanchara/services/trip_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../widgets/bottom_nav_bar.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:async';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class DashboardScreen extends StatefulWidget {
  final String userName;

  const DashboardScreen({super.key, required this.userName});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  bool _gpsAlertShown = false;
  String _userName = 'User';

  // Example dynamic stats
  double _totalDistance = 12.4;
  Duration _totalTime = const Duration(minutes: 54);
  double _avgSpeed = 13.2;
  String _achievement = "🏅 50 km this week!";

  // Carousel controller
  final PageController _pageController = PageController(viewportFraction: 0.9);
  int _currentPage = 0;
  Timer? _autoPlayTimer;

  // Local notifications
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  final List<Map<String, dynamic>> _featureItems = [
    {
      "icon": Icons.eco,
      "title": "🌍 Track your Carbon Footprint",
      "desc": "See how your travel impacts the planet.",
    },
    {
      "icon": Icons.bar_chart,
      "title": "📊 Eco Reports & Travel Insights",
      "desc": "Weekly reports on distance, time & speed.",
    },
    {
      "icon": Icons.card_giftcard,
      "title": "🎁 Earn Rewards",
      "desc": "Get points for eco-friendly travel.",
    },
    {
      "icon": Icons.favorite,
      "title": "❤️ Stay Healthy",
      "desc": "Calories burned & steps walked.",
    },
    {
      "icon": Icons.monetization_on,
      "title": "🚇 Save Money",
      "desc": "Compare fuel vs public transport savings.",
    },
    {
      "icon": Icons.group,
      "title": "🌱 Community Impact",
      "desc": "Together we reduce emissions!",
    },
    {
      "icon": Icons.history,
      "title": "🛣️ Trip History & Analytics",
      "desc": "View your recent trips & patterns.",
    },
    {
      "icon": Icons.safety_divider,
      "title": "🚨 Emergency SOS",
      "desc": "Quick access to emergency help.",
    },
    {
      "icon": Icons.emoji_events,
      "title": "🏆 Leaderboard",
      "desc": "Compare eco scores with others.",
    },
  ];

  @override
  void initState() {
    super.initState();
    _initNotifications(); // Initialize local notifications
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _fetchUsernameFromProfile();

      // Show "Start Trip?" notification after fetching username
      _showStartTripNotification();

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken');

      if (token == null || token.isEmpty) {
        debugPrint("❌ No token available. Skipping service start.");
        return;
      }

      final hasConsent = prefs.getBool('hasGivenConsent') ?? false;
      if (!hasConsent) {
        final consentGiven = await _showConsentDialog();
        if (!consentGiven) return;
        await prefs.setBool('hasGivenConsent', true);
      }

      await TripService.instance.init();
      await TripService.instance.start();
      await _checkGPSStatus();
    });

    // Auto-play carousel every 2 seconds
    _autoPlayTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (_pageController.hasClients) {
        int nextPage = (_currentPage + 1) % _featureItems.length;
        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  Future<void> _initNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    final InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await _flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (details) {
        // Handle action button clicks
        if (details.actionId == 'yes') {
          Navigator.pushNamed(context, '/tripForm');
        } else if (details.actionId == 'no') {
          debugPrint("User declined to start trip.");
        }
      },
    );
  }

  Future<void> _showStartTripNotification() async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'start_trip_channel', // channel id
      'Trip Notifications', // channel name
      channelDescription: 'Notifications for starting trip',
      importance: Importance.max,
      priority: Priority.high,
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction('yes', 'Yes'),
        AndroidNotificationAction('no', 'No'),
      ],
    );

    const NotificationDetails platformDetails =
        NotificationDetails(android: androidDetails);

    await _flutterLocalNotificationsPlugin.show(
      0,
      'You have travelled 10m',
      'Start trip?',
      platformDetails,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoPlayTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkGPSStatus();
    }
  }

  Future<void> _checkGPSStatus() async {
    final gpsOn = await Geolocator.isLocationServiceEnabled();
    if (!gpsOn && !_gpsAlertShown && mounted) {
      _gpsAlertShown = true;
      await showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("Location Services Disabled"),
          content: const Text(
            "Please enable location services to track trips.",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("OK"),
            ),
          ],
        ),
      );
    }
  }

  Future<bool> _showConsentDialog() async {
    final deviceId = await ConsentService.getDeviceId();
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => AlertDialog(
            title: const Text("Permissions Required"),
            content: const Text(
              "Please grant location, notification, and enable GPS to continue.",
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  final loc = await Permission.locationAlways.request();
                  final notif = await Permission.notification.request();
                  await Geolocator.openLocationSettings();
                  await Future.delayed(const Duration(seconds: 2));
                  final gps = await Geolocator.isLocationServiceEnabled();

                  await PermissionApi.logPermission(
                    deviceid: deviceId,
                    permission: 'locationAlways',
                    status: loc.isGranted ? 'granted' : 'denied',
                  );
                  await PermissionApi.logPermission(
                    deviceid: deviceId,
                    permission: 'notification',
                    status: notif.isGranted ? 'granted' : 'denied',
                  );
                  await PermissionApi.logPermission(
                    deviceid: deviceId,
                    permission: 'gps',
                    status: gps ? 'enabled' : 'disabled',
                  );

                  final batteryStatus =
                      await Permission.ignoreBatteryOptimizations.status;
                  if (!batteryStatus.isGranted) {
                    await Permission.ignoreBatteryOptimizations.request();
                  }

                  final allGranted = loc.isGranted && notif.isGranted && gps;
                  Navigator.pop(context, allGranted);
                },
                child: const Text("Grant Permissions"),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _fetchUsernameFromProfile() async {
    final prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString('authToken');
    String? displayName;

    if (token == null || token.isEmpty) {
      try {
        final res = await http.post(
          Uri.parse('https://sanchara-api1.sreecharandesu.in/api/guest'),
          headers: {'Content-Type': 'application/json'},
        );
        final responseBody = jsonDecode(res.body);
        final data = responseBody['data'];
        final guestId = data?['username'];
        if (guestId != null) {
          displayName = "$guestId";
          await prefs.setString('username', displayName);
          await prefs.setString('guestId', guestId);
          setState(() => _userName = displayName!);
        }
      } catch (e) {
        setState(() => _userName = 'Guest');
      }
      return;
    }

    try {
      final res = await http.get(
        Uri.parse('https://sanchara-api1.sreecharandesu.in/api/auth/profile'),
        headers: {'Authorization': 'Bearer $token'},
      );

      final responseBody = jsonDecode(res.body);
      final data = responseBody['data'];
      final user = data?['user'];
      final userId = user?['id'];
      final email = user?['email'];
      final refreshedToken = data?['token'];

      if (userId != null) {
        if (email != null && email.isNotEmpty) {
          displayName = email.split('@').first;
        } else {
          displayName = "$userId";
        }
        await prefs.setString('authToken', refreshedToken ?? token);
        await prefs.setString('username', displayName!);
        await prefs.setString('guestId', userId);
        setState(() => _userName = displayName!);
      } else {
        setState(() => _userName = 'User');
      }
    } catch (e) {
      setState(() => _userName = 'User');
    }
  }

  Widget _buildQuickStatsCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Quick Stats",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem("Distance", "${_totalDistance.toStringAsFixed(1)} km"),
              _buildStatItem("Time", "${_totalTime.inMinutes} min"),
              _buildStatItem("Avg Speed", "${_avgSpeed.toStringAsFixed(1)} km/h"),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String title, String value) {
    return Column(
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 14, color: Colors.black54),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildAchievementsCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Achievements",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 50,
            child: Center(
              child: Text(
                _achievement,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F7FA),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(120),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF56CCF2), Color(0xFF2F80ED), Color(0xFF003366)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "Sanchara",
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          "Welcome, $_userName",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withOpacity(0.85),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Text(" 👋", style: TextStyle(fontSize: 18)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            SizedBox(
              height: 320,
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() => _currentPage = index);
                },
                itemCount: _featureItems.length,
                itemBuilder: (context, index) {
                  final item = _featureItems[index];
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: _currentPage == index ? 10 : 26,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: Colors.grey[200],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(22.0),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 42,
                            backgroundColor: Colors.white,
                            child: Icon(
                              item["icon"],
                              color: Colors.blueAccent,
                              size: 36,
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  item["title"],
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 19,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  item["desc"],
                                  style: const TextStyle(
                                    fontSize: 15,
                                    color: Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_featureItems.length, (index) {
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _currentPage == index ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _currentPage == index
                        ? Colors.grey[800]
                        : Colors.grey[400],
                    borderRadius: BorderRadius.circular(10),
                  ),
                );
              }),
            ),
            const SizedBox(height: 24),
            _buildQuickStatsCard(),
            _buildAchievementsCard(),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, '/tripForm'),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Start Trip", style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF3674B5),
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: 0,
        onTap: (index) {
          const routes = [
            '/dashboard',
            '/tripHistory',
            '/companions',
            '/settings',
          ];
          Navigator.pushNamed(context, routes[index]);
        },
      ),
    );
  }
}
