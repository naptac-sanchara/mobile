import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_application_1/services/consent_service.dart';
import 'package:flutter_application_1/services/permission_api.dart';

Future<void> showConsentDialog(BuildContext context) async {
  // Load any previously saved toggles or OS statuses
  bool allowBg    = await ConsentService.getBackgroundConsent();
  bool allowNotif = await ConsentService.getNotificationConsent();
  bool allowLoc   = await ConsentService.getLocationConsent();

  final osBg    = (await Permission.ignoreBatteryOptimizations.status).isGranted;
  final osNotif = (await Permission.notification.status).isGranted;
  final osLoc   = (await Permission.locationWhenInUse.status).isGranted;

  allowBg    = allowBg    || osBg;
  allowNotif = allowNotif || osNotif;
  allowLoc   = allowLoc   || osLoc;

  await showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => AlertDialog(
      backgroundColor: const Color(0xFFFFFFFF),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.all(24),
      title: const Text(
        'Permissions Needed',
        style: TextStyle(
          color: Color(0xFF333446),
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: StatefulBuilder(builder: (ctx, setState) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Background toggle
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Run in background',
                  style: TextStyle(color: Color(0xFF333446))),
              value: allowBg,
              activeColor: const Color(0xFF3674B5),
              onChanged: (v) => setState(() => allowBg = v),
            ),
            const SizedBox(height: 16),

            // Notifications toggle
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Enable notifications',
                  style: TextStyle(color: Color(0xFF333446))),
              value: allowNotif,
              activeColor: const Color(0xFF3674B5),
              onChanged: (v) => setState(() => allowNotif = v),
            ),
            const SizedBox(height: 16),

            // Location toggle
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Access GPS location',
                  style: TextStyle(color: Color(0xFF333446))),
              value: allowLoc,
              activeColor: const Color(0xFF3674B5),
              onChanged: (v) => setState(() => allowLoc = v),
            ),
          ],
        );
      }),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 8, bottom: 8),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF3674B5),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              // 1. Request background permission if toggled on
              final bgStatus = allowBg
                  ? await Permission.ignoreBatteryOptimizations.request()
                  : PermissionStatus.denied;

              // 2. Request notification permission if toggled on
              final notifStatus = allowNotif
                  ? await Permission.notification.request()
                  : PermissionStatus.denied;

              // 3. Request location permission if toggled on
              final locStatus = allowLoc
                  ? await Permission.locationWhenInUse.request()
                  : PermissionStatus.denied;

              // 4. If location permission granted, trigger high-accuracy prompt
              if (locStatus.isGranted) {
                try {
                  await Geolocator.getCurrentPosition(
                    desiredAccuracy: LocationAccuracy.high,
                  );
                } catch (_) {
                  // Ignored; we'll check GPS below
                }
              }

              // 5. Check GPS service
              bool gpsOn = await Geolocator.isLocationServiceEnabled();
              if (!gpsOn) {
                await Geolocator.openLocationSettings();
                await Future.delayed(const Duration(seconds: 2));
                gpsOn = await Geolocator.isLocationServiceEnabled();
              }

              // 6. Block Continue if any requirement is unmet
              if (!bgStatus.isGranted ||
                  !notifStatus.isGranted ||
                  !locStatus.isGranted ||
                  !gpsOn) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text(
                          'All three permissions and GPS must be enabled to continue')),
                );
                return;
              }

              // 7. Persist and log all outcomes
              final deviceId = await ConsentService.getDeviceId();

              await ConsentService.setBackgroundConsent(true);
              await ConsentService.setNotificationConsent(true);
              await ConsentService.setLocationConsent(true);
              await ConsentService.setConsentGiven(true);

              Future<void> log(String key, PermissionStatus status) =>
                  PermissionApi.logPermission(
                    deviceId: deviceId,
                    permission: key,
                    status: status.name,
                    error: status.isGranted ? null : 'user_denied',
                  );

              await log('background', bgStatus);
              await log('notifications', notifStatus);
              await log('location', locStatus);

              // 8. Close dialog and proceed
              Navigator.of(context).pop();
            },
            child: const Text(
              'Continue',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    ),
  );
}
