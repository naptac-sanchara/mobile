import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:Sanchara/services/consent_service.dart';
import 'package:Sanchara/services/trip_service.dart';
import 'package:Sanchara/main.dart';
import 'package:http/http.dart' as http;

class TripManager {
  TripManager._();
  static final TripManager instance = TripManager._();

  final List<Position> _collected = [];
  Position? _startPosition;
  Position? _lastPos;
  Position? _pendingStart;
  Timer? _autoStartTimer;
  Timer? _stationaryTimer;
  bool _tripStarted = false;
  bool _startNotificationShown = false;
  String? _tripId;
  String _mode = 'walk';
  DateTime? _lastTripEndedAt;

  static const double _startThreshold = 10.0;
  static const double _stationaryThreshold = 20.0;
  static const int _autoStartMin = 1;
  static const int _stationaryMin = 1;
  static const int _cooldownMin = 1;

  final FlutterLocalNotificationsPlugin _notif =
      FlutterLocalNotificationsPlugin();

  void onLocationUpdate(Position pos) async {
    if (pos.accuracy > 50) return;

    if (_lastTripEndedAt != null &&
        DateTime.now().difference(_lastTripEndedAt!) <
            Duration(minutes: _cooldownMin)) {
      return;
    }

    debugPrint("📍 Location update: lat=${pos.latitude}, lng=${pos.longitude}, speed=${pos.speed}");

    if (_tripStarted) {
      _collected.add(pos);
      _checkStationary(pos);
      _lastPos = pos;

      try {
        await TripService.instance.ingestSinglePoint(
          tripId: _tripId!,
          timestamp: pos.timestamp ?? DateTime.now(),
          lat: pos.latitude,
          lng: pos.longitude,
          mode: _mode,
        );
      } catch (e) {
        debugPrint("❌ Error sending single point: $e");
      }

      return;
    }

    _startPosition ??= pos;
    final dist = Geolocator.distanceBetween(
      _startPosition!.latitude,
      _startPosition!.longitude,
      pos.latitude,
      pos.longitude,
    );

    debugPrint("📍 Distance moved: $dist");

    if (dist > _startThreshold && !_startNotificationShown) {
      _pendingStart = pos;
      await _showStartNotification();
      _scheduleAutoStart();
      _startNotificationShown = true;
      _startPosition = null;
    }
  }

  Future<void> _showStartNotification() async {
    const androidDetails = AndroidNotificationDetails(
      'trip_start_chan',
      'Trip Start',
      channelDescription: 'Detect trip start',
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      actions: [
        AndroidNotificationAction('yes', 'Yes', showsUserInterface: true, cancelNotification: true),
        AndroidNotificationAction('no', 'No', showsUserInterface: true, cancelNotification: true),
      ],
    );

    try {
      await _notif.show(
        0,
        'Trip Detected',
        'You moved over 10m. Start trip?',
        const NotificationDetails(android: androidDetails),
      );
      debugPrint("🔔 Start notification shown");
    } catch (e) {
      debugPrint("❌ Error showing start notification: $e");
    }
  }

  void _scheduleAutoStart() {
    _autoStartTimer?.cancel();
    _autoStartTimer = Timer(
      const Duration(minutes: _autoStartMin),
      () => _beginTrip(userInitiated: false),
    );
    debugPrint("⏱️ Auto-start timer scheduled");
  }
void confirmStart() async {
  _autoStartTimer?.cancel();
  _startNotificationShown = false;

  final success = await _beginTrip(userInitiated: true);
  if (!success) return;

  Future.delayed(const Duration(milliseconds: 500), () {
    navigatorKey.currentState?.pushNamed('/tripForm', arguments: {
      'startTime': _collected.first.timestamp ?? DateTime.now(),
      'endTime': DateTime.now(),
      'startLocation': _collected.first,
      'endLocation': _lastPos,
    });
  });

  debugPrint("✅ Trip confirmed by user");
}


  void cancelStart() {
    _autoStartTimer?.cancel();
    _pendingStart = null;
    _startNotificationShown = false;
    debugPrint("🚫 Trip start cancelled by user");
  }

  Future<bool> _beginTrip({required bool userInitiated}) async {
  if (_tripStarted || _tripId != null) return false;

  Position startPos;
  try {
    startPos = _pendingStart ??
        await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.medium,
        );
  } catch (_) {
    return false;
  }

  String token;
  try {
    token = await ConsentService.getAuthToken();
  } catch (e) {
    debugPrint("❌ Cannot start trip: Auth token missing");
    return false;
  }

  final payload = {
    'timestamp': DateTime.now().toUtc().millisecondsSinceEpoch,
    'lat': startPos.latitude,
    'lng': startPos.longitude,
    'deviceId': await ConsentService.getDeviceId(),
    'userInitiated': userInitiated,
    'modes': [_mode],
  };

  final res = await http.post(
    Uri.parse('https://sanchara-api1.sreecharandesu.in/api/trips/start-trip'),
    headers: {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    },
    body: jsonEncode(payload),
  );

  if (res.statusCode == 201) {
    _tripStarted = true;
    _tripId = jsonDecode(res.body)['data']['trip']['id'].toString();
    _collected.clear();
    _collected.add(startPos);
    _lastPos = startPos;
    _startStationaryTimer();

    await TripService.instance.start();
    debugPrint("🚀 Trip started: $_tripId");
    return true;
  } else {
    debugPrint("❌ Failed to start trip: ${res.statusCode} ${res.body}");
    return false;
  }
}


 void _startStationaryTimer() {
  _stationaryTimer?.cancel();
  _stationaryTimer = Timer(const Duration(minutes: _stationaryMin), _endTrip);
  debugPrint("🛑 Stationary timer started at ${DateTime.now()}");
}

void _checkStationary(Position pos) {
  if (_lastPos == null) return;

  final moved = Geolocator.distanceBetween(
    _lastPos!.latitude,
    _lastPos!.longitude,
    pos.latitude,
    pos.longitude,
  );

  debugPrint("🛑 Stationary check: moved=$moved speed=${pos.speed}");

  if (moved < 25 && pos.speed < 1.2) {
    if (!(_stationaryTimer?.isActive ?? false)) {
      debugPrint("🛑 Stationary detected: starting timer");
      _startStationaryTimer();
    }
  } else {
    if (_stationaryTimer?.isActive ?? false) {
      debugPrint("🛑 Movement detected: cancelling stationary timer");
      _stationaryTimer?.cancel();
    }
  }
}



  Future<void> _endTrip() async {
    if (!_tripStarted || _tripId == null) return;

    final points = _collected.map((p) => {
      'clientId': 'pt-${p.timestamp?.millisecondsSinceEpoch ?? DateTime.now().millisecondsSinceEpoch}',
      'timestamp': p.timestamp?.millisecondsSinceEpoch ?? DateTime.now().millisecondsSinceEpoch,
      'lat': p.latitude,
      'lng': p.longitude,
    }).toList();

    try {
      await TripService.instance.ingestBatchPoints(tripId: _tripId!, points: points);
      await _showStopNotification();
      debugPrint("📦 Trip ended and batch points sent");
    } catch (e) {
      debugPrint("❌ Error sending batch points: $e");
    }

    final token = await ConsentService.getAuthToken();
    final stopPayload = {
      'tripId': _tripId,
      'timestamp': DateTime.now().toUtc().millisecondsSinceEpoch,
      'lat': _lastPos?.latitude ?? 0.0,
      'lng': _lastPos?.longitude ?? 0.0,
    };

    try {
      final res = await http.post(
        Uri.parse('https://sanchara-api1.sreecharandesu.in/api/trips/stop-trip'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(stopPayload),
      );

      if (res.statusCode == 200) {
        debugPrint("🛑 Trip successfully stopped");
      } else {
        debugPrint("❌ Failed to stop trip: ${res.statusCode} ${res.body}");
      }
    } catch (e) {
      debugPrint("❌ Error stopping trip: $e");
    }

    

    _tripStarted = false;
    _tripId = null;
    _collected.clear();
    _lastPos = null;
    _startPosition = null;
    _stationaryTimer?.cancel();
    _lastTripEndedAt = DateTime.now();

      await TripService.instance.stop();
    }
  
    Future<void> _showStopNotification() async {
      const androidDetails = AndroidNotificationDetails(
        'trip_stop_chan',
        'Trip Stop',
        channelDescription: 'Detect trip stop',
        importance: Importance.max,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      );
  
      try {
        await _notif.show(
          1,
          'Trip Ended',
          'Trip has ended based on stationary detection.',
          const NotificationDetails(android: androidDetails),
        );
        debugPrint("🔔 Stop notification shown");
      } catch (e) {
        debugPrint("❌ Error showing stop notification: $e");
      }
    }
  
    void setMode(String mode) {
      _mode = mode;
    }

    List<Position> getTripPath() => List.unmodifiable(_collected);
  }
