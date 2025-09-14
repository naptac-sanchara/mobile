// import 'package:flutter/material.dart';
// import 'package:google_maps_flutter/google_maps_flutter.dart';
// import 'package:flutter_application_1/services/trip_manager.dart';

// class TripMapScreen extends StatefulWidget {
//   const TripMapScreen({super.key});

//   @override
//   State<TripMapScreen> createState() => _TripMapScreenState();
// }

// class _TripMapScreenState extends State<TripMapScreen> {
//   GoogleMapController? _mapController;

//   @override
//   Widget build(BuildContext context) {
//     final positions = TripManager.instance.getTripPath(); // Add this method to TripManager

//     final polyline = Polyline(
//       polylineId: const PolylineId("trip"),
//       color: Colors.blue,
//       width: 4,
//       points: positions.map((p) => LatLng(p.latitude, p.longitude)).toList(),
//     );

//     final markers = <Marker>{};
//     if (positions.isNotEmpty) {
//       markers.add(Marker(
//         markerId: const MarkerId("start"),
//         position: LatLng(positions.first.latitude, positions.first.longitude),
//         infoWindow: const InfoWindow(title: "Start"),
//       ));
//       markers.add(Marker(
//         markerId: const MarkerId("end"),
//         position: LatLng(positions.last.latitude, positions.last.longitude),
//         infoWindow: const InfoWindow(title: "End"),
//       ));
//     }

//     return Scaffold(
//       appBar: AppBar(
//         title: const Text("Trip Map"),
//         backgroundColor: const Color(0xFF00B9F1),
//       ),
//       body: GoogleMap(
//         initialCameraPosition: CameraPosition(
//           target: positions.isNotEmpty
//               ? LatLng(positions.last.latitude, positions.last.longitude)
//               : const LatLng(17.123, 78.123),
//           zoom: 15,
//         ),
//         polylines: {polyline},
//         markers: markers,
//         onMapCreated: (controller) => _mapController = controller,
//         myLocationEnabled: true,
//         myLocationButtonEnabled: true,
//       ),
//     );
//   }
// }
