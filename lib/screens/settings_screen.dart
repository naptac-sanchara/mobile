import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/consent_service.dart';
import '../widgets/bottom_nav_bar.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Design palette
  static const Color _bgGray       = Color(0xFFF2F7FA);
  static const Color _white        = Color(0xFFFFFFFF);
  static const Color _neutralGray  = Color(0xFF333446);
  static const Color _accentBlue   = Color(0xFF3674B5);

  bool _allowBackground    = false;
  bool _allowNotifications = false;
  bool _allowGPS           = false;

  @override
  void initState() {
    super.initState();
    _initializeToggles();
  }

  Future<void> _initializeToggles() async {
    // Stored values
    final storedBg    = await ConsentService.getBackgroundConsent();
    final storedNotif = await ConsentService.getNotificationConsent();
    final storedGPS   = await ConsentService.getLocationConsent();

    // Live OS permission statuses
    final osBg    = (await Permission.ignoreBatteryOptimizations.status).isGranted;
    final osNotif = (await Permission.notification.status).isGranted;
    final osGPS   = (await Permission.locationWhenInUse.status).isGranted;

    setState(() {
      _allowBackground    = storedBg    || osBg;
      _allowNotifications = storedNotif || osNotif;
      _allowGPS           = storedGPS   || osGPS;
    });
  }

  Future<void> _onToggle({
    required String key,
    required bool newValue,
  }) async {
    Permission perm;
    switch (key) {
      case 'background':
        perm = Permission.ignoreBatteryOptimizations;
        break;
      case 'notifications':
        perm = Permission.notification;
        break;
      case 'gps':
        perm = Permission.locationWhenInUse;
        break;
      default:
        return;
    }

    // Request system dialog if toggling on
    var status = await perm.status;
    if (newValue && !status.isGranted) {
      status = await perm.request();
    }

    // If permanently denied, offer settings
    if (status.isPermanentlyDenied) {
      await showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("Permission Required"),
          content: Text(
            "Please enable ${key == 'gps' ? 'Location' : key.capitalize()} "
            "permission in app settings.",
          ),
          actions: [
            TextButton(
              onPressed: () {
                openAppSettings();
                Navigator.of(context).pop();
              },
              child: const Text("Open Settings"),
            )
          ],
        ),
      );
    }

    // Update local state
    final granted = status.isGranted;
    setState(() {
      if (key == 'background') {
        _allowBackground = granted;
      } else if (key == 'notifications') {
        _allowNotifications = granted;
      } else if (key == 'gps') {
        _allowGPS = granted;
      }
    });

    // Persist in ConsentService
    switch (key) {
      case 'background':
        await ConsentService.setBackgroundConsent(granted);
        break;
      case 'notifications':
        await ConsentService.setNotificationConsent(granted);
        break;
      case 'gps':
        await ConsentService.setLocationConsent(granted);
        break;
    }
    await ConsentService.setConsentGiven(true);
  }

  Future<void> _logout() async {
    // Clear all SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    // Clear secure storage
    final secure = const FlutterSecureStorage();
    await secure.deleteAll();

    // Reset consent flags
    await ConsentService.resetConsent();

    // Navigate to login, removing back stack
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
  }

  Widget _buildSwitchTile({
    required String keyName,
    required String title,
    required String subtitle,
    required bool value,
  }) {
    return SwitchListTile(
      tileColor: _white,
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: TextStyle(color: _neutralGray)),
      subtitle: Text(subtitle, style: TextStyle(color: _neutralGray.withOpacity(0.7))),
      value: value,
      activeColor: _accentBlue,
      onChanged: (v) => _onToggle(key: keyName, newValue: v),
    );
  }

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _logout,
        icon: const Icon(Icons.logout, color: Colors.white),
        label: const Text("Logout"),
        style: ElevatedButton.styleFrom(
          backgroundColor: _accentBlue,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(fontSize: 16, color: Colors.white),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgGray,
      appBar: AppBar(
        title: const Text("Settings"),
        backgroundColor: _accentBlue,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: ListView(
          children: [
            _buildSwitchTile(
              keyName: 'background',
              title: 'Allow Background Running',
              subtitle: 'Keep app active for trip tracking',
              value: _allowBackground,
            ),
            const SizedBox(height: 16),
            _buildSwitchTile(
              keyName: 'notifications',
              title: 'Enable Notifications',
              subtitle: 'Receive trip reminders and updates',
              value: _allowNotifications,
            ),
            const SizedBox(height: 16),
            _buildSwitchTile(
              keyName: 'gps',
              title: 'Allow GPS Location Access',
              subtitle: 'Detect trip start and end automatically',
              value: _allowGPS,
            ),
            const SizedBox(height: 32),
            _buildLogoutButton(),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: 3,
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

// Helper extension to capitalize strings
extension StringCapitalization on String {
  String capitalize() {
    if (isEmpty) return this;
    return this[0].toUpperCase() + substring(1);
  }
}
