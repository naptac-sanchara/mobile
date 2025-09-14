// import 'package:activity_recognition_flutter/activity_recognition_flutter.dart';
// import 'package:flutter_application_1/services/trip_manager.dart';
// import 'package:flutter/foundation.dart';
// import 'package:permission_handler/permission_handler.dart';

// class ActivityService {
//   ActivityService._();
//   static final ActivityService instance = ActivityService._();

//   final ActivityRecognition _activityRecognition = ActivityRecognition();
//   Stream<ActivityEvent>? _activityStream;

//   Future<void> init() async {
//     try {
//       var status = await Permission.activityRecognition.status;
//       if (!status.isGranted) {
//         status = await Permission.activityRecognition.request();
//         if (!status.isGranted) {
//           debugPrint("❌ Activity Recognition permission denied");
//           return;
//         }
//       }

//       _activityStream = _activityRecognition.activityStream();
//       _activityStream?.listen(_handleActivity, onError: (e) {
//         debugPrint("❌ Activity stream error: $e");
//       });

//       debugPrint("🚶 Activity stream started");
//     } catch (e) {
//       debugPrint("❌ ActivityService init error: $e");
//     }
//   }

//   void _handleActivity(ActivityEvent event) {
//     final type = event.type;
//     debugPrint("🧠 Detected activity: $type");

//     switch (type) {
//       case ActivityType.WALKING:
//       case ActivityType.RUNNING:
//         TripManager.instance.setMode("walk");
//         break;
//       case ActivityType.IN_VEHICLE:
//         TripManager.instance.setMode("vehicle");
//         break;
//       case ActivityType.ON_BICYCLE:
//         TripManager.instance.setMode("bicycle");
//         break;
//       case ActivityType.STILL:
//         TripManager.instance.setMode("still");
//         // TripManager.instance.onStillDetected(); // optional
//         break;
//       default:
//         TripManager.instance.setMode("unknown");
//         break;
//     }
//   }
// }
