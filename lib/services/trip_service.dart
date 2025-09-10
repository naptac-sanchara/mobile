import 'dart:async';
import 'dart:convert';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_application_1/services/consent_service.dart';

typedef TripCallback = void Function(Map<String, String> tripInfo);

class TripService {
  TripService._();
  static final TripService instance = TripService._();

  // Callback holders
  TripCallback? _onTripStarted;
  TripCallback? _onTripStopped;

  // Notifications plugin
  final FlutterLocalNotificationsPlugin _notif =
      FlutterLocalNotificationsPlugin();

  // Location subscription
  StreamSubscription<Position>? _positionSub;

  // Internal state
  Position? _startPosition;
  Position? _pendingStart;
  bool _tripStarted = false;
  String? _tripId;
  Timer? _autoStartTimer;
  Timer? _stationaryTimer;
  final List<Position> _collected = [];
  Position? _lastPos;

  // Thresholds
  static const double _startThreshold = 200.0;
  static const double _stationaryThreshold = 20.0;
  static const int _autoStartMin = 2;
  static const int _stationaryMin = 10;

  /// Initialize notifications + background service
  Future<void> init() async {
    // Initialize notifications
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    await _notif.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: (details) {
        if (details.payload == 'START') {
          _confirmStart();
        } else {
          _cancelStart();
        }
      },
    );

    // Configure background service
    await FlutterBackgroundService().configure(
      androidConfiguration: AndroidConfiguration(
        onStart: _onServiceStart,
        autoStart: true,
        isForegroundMode: true,
        notificationChannelId: 'trip_track',
        initialNotificationTitle: 'Trip Tracking',
        initialNotificationContent: 'Monitoring your movement…',
        foregroundServiceNotificationId: 888,
      ),
      iosConfiguration: IosConfiguration(
        autoStart: true,
        onForeground: _onServiceStart,
        onBackground: (_) async => true,
      ),
    );

    // Start the service
    await FlutterBackgroundService().startService();
  }

  /// Public API: hook up your UI callbacks
  void startTracking({
    required TripCallback onTripStarted,
    required TripCallback onTripStopped,
  }) {
    _onTripStarted = onTripStarted;
    _onTripStopped = onTripStopped;
  }

  @pragma('vm:entry-point')
  static void _onServiceStart(ServiceInstance service) async {
    final svc = TripService.instance;
    // Ensure permissions + GPS
    final perms = await ConsentService.requestAllPermissions(
      background: true,
      notifications: true,
      location: true,
    );
    final ok = perms['location']?.isGranted == true &&
        await Geolocator.isLocationServiceEnabled();
    if (!ok) return;

    svc._positionSub?.cancel();
    svc._positionSub = Geolocator.getPositionStream(
      locationSettings:
          const LocationSettings(accuracy: LocationAccuracy.best, distanceFilter: 20),
    ).listen(svc._onLocationUpdate);
  }

  Future<void> _onLocationUpdate(Position pos) async {
    if (_tripStarted) {
      _collected.add(pos);
      _checkStationary(pos);
      _lastPos = pos;
      return;
    }

    // Mark potential start location
    _startPosition ??= pos;
    final dist = Geolocator.distanceBetween(
      _startPosition!.latitude,
      _startPosition!.longitude,
      pos.latitude,
      pos.longitude,
    );

    if (dist > _startThreshold) {
      _pendingStart = pos;
      await _showStartNotification();
      _scheduleAutoStart();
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
      actions: [
        AndroidNotificationAction('yes', 'Yes', showsUserInterface: true, cancelNotification: true),
        AndroidNotificationAction('no',  'No',  showsUserInterface: true, cancelNotification: true),
      ],
    );
    await _notif.show(
      0,
      'Trip Detected',
      'You moved over ${_startThreshold.toInt()} m. Start trip?',
      const NotificationDetails(android: androidDetails),
      payload: 'START',
    );
  }

  void _confirmStart() {
    _autoStartTimer?.cancel();
    _beginTrip(userInitiated: true);
  }

  void _cancelStart() {
    _autoStartTimer?.cancel();
    _pendingStart = null;
  }

  void _scheduleAutoStart() {
    _autoStartTimer?.cancel();
    _autoStartTimer = Timer(
      const Duration(minutes: _autoStartMin),
      () => _beginTrip(userInitiated: false),
    );
  }

  Future<void> _beginTrip({required bool userInitiated}) async {
    if (_tripStarted) return;

    final startPos = _pendingStart ??
        await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.best);

    // Build payload
    final payload = {
      'timestamp': DateTime.now().toUtc().millisecondsSinceEpoch,
      'lat': startPos.latitude,
      'lng': startPos.longitude,
      'deviceId': await ConsentService.getDeviceId(),
      'modes':     ['walk', 'car'],
      'companions': [{'name': 'A', 'phone': '...'}],
      'destLat':   12.91,
      'destLng':   77.59,
      'destAddress': 'Some place',
      'userInitiated': userInitiated,
    };

    final res = await http.post(
      Uri.parse('https://sanchara-api1.sreecharandesu.in/api/trips/start-trip'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (res.statusCode == 201) {
      final map = jsonDecode(res.body) as Map<String, dynamic>;
      _tripId = map['data']?['trip']?['id']?.toString();
      _tripStarted = true;
      _collected
        ..clear()
        ..add(startPos);
      _lastPos = startPos;
      _pendingStart = null;
      _autoStartTimer?.cancel();
      _startStationaryTimer();

      // Notify UI
      _onTripStarted?.call({
        'id':     _tripId!,
        'start':  '${startPos.latitude},${startPos.longitude}',
        'mode':   'walk',
        'time':   DateTime.now().toIso8601String(),
        'title':  'Trip started',
      });
    }
  }

  void _startStationaryTimer() {
    _stationaryTimer?.cancel();
    _stationaryTimer = Timer(
      const Duration(minutes: _stationaryMin),
      _endTrip,
    );
  }

  void _checkStationary(Position pos) {
    if (_lastPos == null) return;
    final moved = Geolocator.distanceBetween(
      _lastPos!.latitude,
      _lastPos!.longitude,
      pos.latitude,
      pos.longitude,
    );
    if (moved < _stationaryThreshold && pos.speed < 0.5) {
      if (!(_stationaryTimer?.isActive ?? false)) _startStationaryTimer();
    } else {
      _stationaryTimer?.cancel();
    }
  }

  Future<void> _endTrip() async {
    if (!_tripStarted || _tripId == null) return;

    final payload = {
      'deviceId': await ConsentService.getDeviceId(),
      'tripId':   _tripId,
      'positions': _collected.map((p) => {
            'lat': p.latitude,
            'lon': p.longitude,
            'timestamp': p.timestamp.toIso8601String(),
            'accuracy':  p.accuracy,
          }).toList(),
    };

    await http.post(
      Uri.parse('https://sanchara-api1.sreecharandesu.in/api/trips/stop-trip'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    _tripStarted = false;
    _stationaryTimer?.cancel();

    _onTripStopped?.call({
      'id':     _tripId!,
      'end':    DateTime.now().toIso8601String(),
      'title':  'Trip ended',
      'mode':   'walk',
      'time':   '...'
    });

    _tripId = null;
    _collected.clear();
    _lastPos = null;
    _startPosition = null;
  }

  Future<void> dispose() async {
    await _positionSub?.cancel();
    _autoStartTimer?.cancel();
    _stationaryTimer?.cancel();
  }
}
