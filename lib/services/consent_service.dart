import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

class ConsentService {
  // Keys for SharedPreferences
  static const _keyBackground     = 'allowBackground';
  static const _keyNotifications  = 'allowNotifications';
  static const _keyLocation       = 'allowGPS';
  static const _keyGivenConsent   = 'hasGivenConsent';
  static const _keyDeviceId       = 'deviceId';

  // ——————————————————————
  // Persisted Setters
  // ——————————————————————
  static Future<void> setBackgroundConsent(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyBackground, value);
  }

  static Future<void> setNotificationConsent(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyNotifications, value);
  }

  static Future<void> setLocationConsent(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLocation, value);
  }

  static Future<void> setConsentGiven(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyGivenConsent, value);
  }

  static Future<void> setDeviceId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyDeviceId, id);
  }

  // ——————————————————————
  // Persisted Getters
  // ——————————————————————
  static Future<bool> getBackgroundConsent() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyBackground) ?? false;
  }

  static Future<bool> getNotificationConsent() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyNotifications) ?? false;
  }

  static Future<bool> getLocationConsent() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyLocation) ?? false;
  }

  static Future<bool> hasGivenConsent() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyGivenConsent) ?? false;
  }

  static Future<String> getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyDeviceId) ?? 'unknown';
  }

  // ——————————————————————
  // Device-Level Checks
  // ——————————————————————
  static Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  // ——————————————————————
  // OS Permission Requests
  // ——————————————————————
  static Future<PermissionStatus> requestBackgroundPermission() async {
    return await Permission.ignoreBatteryOptimizations.request();
  }

  static Future<PermissionStatus> requestNotificationPermission() async {
    return await Permission.notification.request();
  }

  static Future<PermissionStatus> requestLocationPermission() async {
    return await Permission.locationWhenInUse.request();
  }

  /// 🚀 Requests location permission and ensures GPS is ON.
  /// Returns true only if both are granted and GPS is enabled.
  static Future<bool> requestLocationWithGPSCheck() async {
    final status = await Permission.locationWhenInUse.request();
    if (!status.isGranted) return false;

    bool gpsEnabled = await Geolocator.isLocationServiceEnabled();
    if (!gpsEnabled) {
      await Geolocator.openLocationSettings();
      await Future.delayed(const Duration(seconds: 2));
      gpsEnabled = await Geolocator.isLocationServiceEnabled();
    }

    return gpsEnabled;
  }

  /// 🧠 Convenience method: save toggles, mark consent given,
  /// and fire all permission requests. Returns map of results.
  static Future<Map<String, PermissionStatus>> requestAllPermissions({
    required bool background,
    required bool notifications,
    required bool location,
  }) async {
    await setBackgroundConsent(background);
    await setNotificationConsent(notifications);
    await setLocationConsent(location);
    await setConsentGiven(true);

    final results = <String, PermissionStatus>{};

    if (background) {
      results['background'] = await requestBackgroundPermission();
    }
    if (notifications) {
      results['notifications'] = await requestNotificationPermission();
    }
    if (location) {
      final granted = await requestLocationWithGPSCheck();
      results['location'] = granted ? PermissionStatus.granted : PermissionStatus.denied;
    }

    return results;
  }

  // ——————————————————————
  // Reset All Flags (e.g. on Logout)
  // ——————————————————————
  static Future<void> resetConsent() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyBackground);
    await prefs.remove(_keyNotifications);
    await prefs.remove(_keyLocation);
    await prefs.remove(_keyGivenConsent);
  }
}
