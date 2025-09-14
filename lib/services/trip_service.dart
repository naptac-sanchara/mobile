import 'dart:convert';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:Sanchara/services/trip_manager.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:Sanchara/services/consent_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:Sanchara/main.dart';

@pragma('vm:entry-point')
void onServiceStart(ServiceInstance service) async {
  await TripService.instance.handleServiceStart(service);
}

class TripService {
  TripService._();
  static final TripService instance = TripService._();

  final FlutterLocalNotificationsPlugin _notif =
      FlutterLocalNotificationsPlugin();

  FlutterLocalNotificationsPlugin get notif => _notif;

  Future<void> init() async {
    debugPrint("🔧 TripService.init() called");

    const AndroidNotificationChannel trackingChannel =
        AndroidNotificationChannel(
          'trip_track',
          'Trip Tracking',
          description: 'Used for trip tracking service',
          importance: Importance.high,
        );

    const AndroidNotificationChannel startChannel = AndroidNotificationChannel(
      'trip_start_chan',
      'Trip Start',
      description: 'Detect trip start',
      importance: Importance.max,
    );

    const AndroidNotificationChannel stopChannel = AndroidNotificationChannel(
      'trip_stop_chan',
      'Trip Stop',
      description: 'Notify when trip ends',
      importance: Importance.high,
    );

    const AndroidNotificationChannel permissionChannel =
        AndroidNotificationChannel(
          'permission_chan',
          'Permission Required',
          description: 'Informs user about missing permissions',
          importance: Importance.max,
        );

    final androidNotif = _notif
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidNotif?.createNotificationChannel(trackingChannel);
    await androidNotif?.createNotificationChannel(startChannel);
    await androidNotif?.createNotificationChannel(stopChannel);
    await androidNotif?.createNotificationChannel(permissionChannel);
    debugPrint("✅ Notification channels created");
      final batteryStatus = await Permission.ignoreBatteryOptimizations.status;
  if (!batteryStatus.isGranted) {
    debugPrint("⚠️ Requesting battery optimization exclusion");
    await Permission.ignoreBatteryOptimizations.request();
  }

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();

    await _notif.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: (details) {
        final actionId = details.actionId;
        debugPrint("🔔 Notification action received: $actionId");
        if (actionId == 'yes') {
          TripManager.instance.confirmStart();
          
        }
        if (actionId == 'no') {
          TripManager.instance.cancelStart();
        }
      },
    );
    debugPrint("✅ Notification system initialized");

    await FlutterBackgroundService().configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onServiceStart, // ✅ Top-level entry point
        autoStart: true,
        isForegroundMode: true,
        notificationChannelId: 'trip_track',
        initialNotificationTitle: 'Trip Tracking',
        initialNotificationContent: 'Tracking your movement…',
        foregroundServiceNotificationId: 888,
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: onServiceStart,
        onBackground: (_) async => true,
      ),
    );
    debugPrint("✅ Background service configured");
  }

  Future<void> start() async {
    debugPrint("🚀 TripService.start() called");

    if (await Permission.notification.isDenied) {
      debugPrint("⚠️ Notification permission denied, requesting...");
      await Permission.notification.request();
    }

    await FlutterBackgroundService().startService();
    debugPrint("✅ Background service started");
  }

  Future<void> stop() async {
    debugPrint("🛑 TripService.stop() called");
    FlutterBackgroundService().invoke("stopService");
  }

  Future<void> handleServiceStart(ServiceInstance service) async {
    debugPrint("🚀 handleServiceStart triggered");

    final notif = TripService.instance._notif;

    final locationStatus = await Permission.locationAlways.status;
   final notifStatus = await Permission.notification.status;

    final gpsEnabled = await Geolocator.isLocationServiceEnabled();

    debugPrint("🔍 Permissions check:");
    debugPrint("   LocationAlways: ${locationStatus.isGranted}");
    debugPrint("   Notification: ${notifStatus.isGranted}");
    debugPrint("   GPS Enabled: $gpsEnabled");

    final ok = locationStatus.isGranted && notifStatus.isGranted && gpsEnabled;

    if (!ok) {
      debugPrint("❌ Missing permissions or GPS disabled");

      const androidDetails = AndroidNotificationDetails(
        'permission_chan',
        'Permission Required',
        channelDescription: 'Informs user about missing permissions',
        importance: Importance.max,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      );

      await notif.show(
        1,
        'Permissions Required',
        'Location, notifications, and GPS must be enabled.',
        const NotificationDetails(android: androidDetails),
      );
      return;
    }

    debugPrint("✅ Permissions OK, starting location stream");

    Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 5,
      ),
    ).listen((pos) {
      debugPrint(
        "📍 Location update received: lat=${pos.latitude}, lng=${pos.longitude}, speed=${pos.speed}",
      );
      TripManager.instance.onLocationUpdate(pos);
    });

    debugPrint("📡 Location stream active");
  }

  Future<void> ingestSinglePoint({
    required String tripId,
    required DateTime timestamp,
    required double lat,
    required double lng,
    required String mode,
  }) async {
    debugPrint("📤 Sending single point: $lat, $lng");

    final token = await ConsentService.getAuthToken();

    final payload = {
      'tripId': tripId,
      'timestamp': timestamp.toUtc().millisecondsSinceEpoch,
      'lat': lat,
      'lng': lng,
      'mode': mode,
    };

    try {
      final res = await http.post(
        Uri.parse(
          'https://sanchara-api1.sreecharandesu.in/api/trips/ingest-location',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(payload),
      );

      if (res.statusCode == 201) {
        debugPrint("✅ Single point ingested");
      } else {
        debugPrint("❌ Failed to ingest point: ${res.body}");
      }
    } catch (e) {
      debugPrint("❌ Error ingesting point: $e");
    }
  }

  Future<void> ingestBatchPoints({
    required String tripId,
    required List<Map<String, dynamic>> points,
  }) async {
    debugPrint("📤 Sending batch points: ${points.length} points");

    final token = await ConsentService.getAuthToken();

    final payload = {'tripId': tripId, 'points': points};

    try {
      final res = await http.post(
        Uri.parse(
          'https://sanchara-api1.sreecharandesu.in/api/trips/batch-ingest',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(payload),
      );

      if (res.statusCode == 201) {
        debugPrint("✅ Batch points ingested");
      } else {
        debugPrint("❌ Batch ingest failed: ${res.body}");
      }
    } catch (e) {
      debugPrint("❌ Error in batch ingest: $e");
    }
  }
}
