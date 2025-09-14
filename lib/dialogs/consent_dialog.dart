import 'package:flutter/material.dart';
import 'package:Sanchara/main.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:geolocator/geolocator.dart';
import 'package:Sanchara/services/consent_service.dart';
import 'package:Sanchara/services/permission_api.dart';

Future<bool> showConsentDialog(BuildContext context) async {
  bool allowBg = await ConsentService.getBackgroundConsent();
  bool allowNotif = await ConsentService.getNotificationConsent();
  bool allowLoc = await ConsentService.getLocationConsent();

  final osBg = await Permission.ignoreBatteryOptimizations.request();
  final osNotif = await Permission.notification.request();
  final osLoc = await Permission.locationAlways.request();

  allowBg = allowBg || osBg.isGranted;
  allowNotif = allowNotif || osNotif.isGranted;
  allowLoc = allowLoc || osLoc.isGranted;

  bool bg = allowBg;
  bool notif = allowNotif;
  bool loc = allowLoc;

  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      contentPadding: const EdgeInsets.all(20),
      title: const Text(
        'Permissions Needed',
        style: TextStyle(
          color: Color(0xFF333446),
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: StatefulBuilder(builder: (ctx, setState) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildRequirementTile(
              "Allow app to run in background",
              "Required to keep tracking active.",
              bg,
              () => setState(() => bg = !bg),
            ),
            const SizedBox(height: 12),
            _buildRequirementTile(
              "Enable notifications",
              "Important alerts & updates.",
              notif,
              () => setState(() => notif = !notif),
            ),
            const SizedBox(height: 12),
            _buildRequirementTile(
              "Access GPS location",
              "Needed for trip tracking.",
              loc,
              () => setState(() => loc = !loc),
            ),
          ],
        );
      }),
      actions: [
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF3674B5),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          onPressed: () async {
            Navigator.of(context).pop(); // Close dialog

            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (_) => const Center(child: CircularProgressIndicator()),
            );

            final results = await ConsentService.requestAllPermissions(
              background: bg,
              notifications: notif,
              location: loc,
            );

            final bgStatus = results['background'] ?? PermissionStatus.denied;
            final notifStatus = results['notifications'] ?? PermissionStatus.denied;
            final locStatus = results['location'] ?? PermissionStatus.denied;

            bool gpsOn = await Geolocator.isLocationServiceEnabled();
            if (!gpsOn) {
              await Geolocator.openLocationSettings();
              await Future.delayed(const Duration(seconds: 2));
              gpsOn = await Geolocator.isLocationServiceEnabled();
            }

            final allGranted = bgStatus.isGranted &&
                notifStatus.isGranted &&
                locStatus.isGranted &&
                gpsOn;

            Navigator.of(context).pop(); // Close loading

            if (!allGranted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('All three permissions and GPS must be enabled to continue.'),
                ),
              );
              Navigator.of(context).pop(false); // ❌ Block dashboard
              return;
            }

            final deviceId = await ConsentService.getDeviceId();

            await ConsentService.setBackgroundConsent(true);
            await ConsentService.setNotificationConsent(true);
            await ConsentService.setLocationConsent(true);
            await ConsentService.setConsentGiven(true);

            Future<void> log(String key, PermissionStatus status) =>
                PermissionApi.logPermission(
                  deviceid: deviceId,
                  permission: key,
                  status: status.name,
                  error: status.isGranted ? null : 'user_denied',
                );

            await log('background', bgStatus);
            await log('notifications', notifStatus);
            await log('location', locStatus);

            Navigator.of(context).pop(true); // ✅ Allow dashboard
          },
          child: const Text(
            'Continue',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );

  return result ?? false;
}


Widget _buildRequirementTile(
  String title,
  String subtitle,
  bool checked,
  VoidCallback onTap,
) {
  return InkWell(
    onTap: onTap,
    child: Row(
      children: [
        Icon(
          checked ? Icons.check_circle : Icons.radio_button_unchecked,
          color: checked ? const Color(0xFF3674B5) : Colors.grey,
          size: 28,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF333446),
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
