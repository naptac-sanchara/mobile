import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_application_1/dialogs/consent_dialog.dart';
import 'package:flutter_application_1/services/consent_service.dart';
import 'package:flutter_application_1/services/trip_service.dart';
import '../widgets/bottom_nav_bar.dart';

class DashboardScreen extends StatefulWidget {
  final bool showConsent;
  const DashboardScreen({super.key, required this.showConsent});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final List<Map<String, String>> _todayTrips = [];

  @override
  void initState() {
    super.initState();
    // Wait until first frame so context is available for dialogs/snackbars
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkConsentAndStartTracking();
    });
  }

  Future<void> _checkConsentAndStartTracking() async {
    // 1️⃣ Show consent dialog if needed
    final hasConsent = await ConsentService.hasGivenConsent();
    if (widget.showConsent && !hasConsent) {
      await showConsentDialog(context);
    }

    // 2️⃣ Re-verify location permission & GPS
    final locStatus = await Permission.locationWhenInUse.status;
    final gpsOn = await ConsentService.isLocationServiceEnabled();
    if (!locStatus.isGranted || !gpsOn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Location permission & GPS must be enabled"),
        ),
      );
      return;
    }

    // 3️⃣ Initialize background trip service
    await TripService.instance.init();

    // 4️⃣ Hook up UI callbacks to TripService
    TripService.instance.startTracking(
      onTripStarted: _onTripStarted,
      onTripStopped: _onTripStopped,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Trip tracking initialized")),
    );
  }

  /// Called by TripService when a new trip is started
  void _onTripStarted(Map<String, String> tripInfo) {
    setState(() {
      _todayTrips.add(tripInfo);
    });
  }

  /// Called by TripService when a trip is stopped
  void _onTripStopped(Map<String, String> tripInfo) {
    setState(() {
      // Remove old entry, then add updated info
      _todayTrips.removeWhere((t) => t['id'] == tripInfo['id']);
      _todayTrips.add(tripInfo);
    });
  }

  IconData _modeIcon(String mode) {
    switch (mode.toLowerCase()) {
      case 'bus':
        return Icons.directions_bus;
      case 'car':
        return Icons.directions_car;
      case 'walk':
        return Icons.directions_walk;
      case 'train':
        return Icons.train;
      case 'bike':
        return Icons.pedal_bike;
      default:
        return Icons.directions;
    }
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
              colors: [Color(0xFF00B9F1), Color(0xFF002970)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  SizedBox(height: 20),
                  Text(
                    "Welcome, NANDINI 👋",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "Here are your trips for today",
                    style: TextStyle(fontSize: 16, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: _todayTrips.isEmpty
            ? const Center(
                child: Text(
                  "No trips recorded today",
                  style: TextStyle(fontSize: 16, color: Color(0xFF666666)),
                ),
              )
            : ListView.separated(
                itemCount: _todayTrips.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  final trip = _todayTrips[index];
                  return Card(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    elevation: 4,
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFF00B9F1),
                        child: Icon(
                          _modeIcon(trip["mode"] ?? ""),
                          color: Colors.white,
                        ),
                      ),
                      title: Text(
                        trip["title"] ?? "",
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF002970),
                        ),
                      ),
                      subtitle: Text(
                        "Mode: ${trip["mode"]} • ${trip["time"]}",
                        style: const TextStyle(color: Color(0xFF444444)),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.edit, color: Color(0xFF00B9F1)),
                        onPressed: () {
                          // TODO: Navigate to edit trip screen
                        },
                      ),
                    ),
                  );
                },
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.pushNamed(context, '/tripForm');
        },
        icon: const Icon(Icons.add),
        label: const Text("Start Trip"),
        backgroundColor: const Color(0xFF00B9F1),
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
