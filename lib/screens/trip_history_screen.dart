import 'package:flutter/material.dart';
import '../widgets/bottom_nav_bar.dart';

class TripHistoryScreen extends StatelessWidget {
  const TripHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, String>> tripList = [
      {
        "origin": "Santhanuthalapadu",
        "destination": "Ongole",
        "mode": "Bus",
        "time": "08:00 AM - 08:45 AM",
        "purpose": "Work",
      },
      {
        "origin": "Ongole",
        "destination": "Guntur",
        "mode": "Train",
        "time": "06:30 PM - 08:00 PM",
        "purpose": "Visit",
      },
      {
        "origin": "Guntur",
        "destination": "Vijayawada",
        "mode": "Car",
        "time": "09:00 AM - 10:15 AM",
        "purpose": "Meeting",
      },
      {
        "origin": "Vijayawada",
        "destination": "Hyderabad",
        "mode": "Flight",
        "time": "02:00 PM - 03:10 PM",
        "purpose": "Conference",
      },
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF2F7FA),
      appBar: AppBar(
        title: const Text(
          "Trip History",
          style: TextStyle(
            color: Color(0xFF333446), // updated heading color
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(
          color: Color(0xFF333446), // back arrow also gray
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: tripList.isEmpty
            ? const Center(
                child: Text(
                  "No trips recorded yet",
                  style: TextStyle(color: Color(0xFF666666)),
                ),
              )
            : ListView.builder(
                itemCount: tripList.length,
                itemBuilder: (context, index) {
                  final trip = tripList[index];
                  return Card(
                    color: Colors.white, // pure white card background
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(
                        color: Color(0xFFDDDDDD), // light gray border
                        width: 1,
                      ),
                    ),
                    elevation: 0, // remove shadow/pinkish effect
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: ListTile(
                      leading: const Icon(
                        Icons.location_on,
                        color: Color(0xFF3674B5),
                      ),
                      title: Text(
                        "${trip["origin"]} → ${trip["destination"]}",
                        style: const TextStyle(
                          color: Color(0xFF333446),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        "Mode: ${trip["mode"]} • ${trip["time"]}\nPurpose: ${trip["purpose"]}",
                        style: const TextStyle(color: Color(0xFF666666)),
                      ),
                      isThreeLine: true,
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'edit') {
                            // TODO: Navigate to edit screen
                          } else if (value == 'delete') {
                            // TODO: Delete trip from backend
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(value: 'edit', child: Text("Edit")),
                          PopupMenuItem(value: 'delete', child: Text("Delete")),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: 1, // Trip History is index 1
        onTap: (index) {
          if (index == 0) Navigator.pushNamed(context, '/dashboard');
          if (index == 1) Navigator.pushNamed(context, '/tripHistory');
          if (index == 2) Navigator.pushNamed(context, '/companions');
          if (index == 3) Navigator.pushNamed(context, '/settings');
        },
      ),
    );
  }
}
