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
        "purpose": "Work"
      },
      {
        "origin": "Ongole",
        "destination": "Guntur",
        "mode": "Train",
        "time": "06:30 PM - 08:00 PM",
        "purpose": "Visit"
      },
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF2F7FA),
      appBar: AppBar(
        title: const Text("Trip History"),
        backgroundColor: const Color(0xFF00B9F1),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: tripList.isEmpty
            ? const Center(child: Text("No trips recorded yet"))
            : ListView.builder(
                itemCount: tripList.length,
                itemBuilder: (context, index) {
                  final trip = tripList[index];
                  return Card(
                    elevation: 2,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: ListTile(
                      leading: const Icon(Icons.location_on,
                          color: Color(0xFF00B9F1)),
                      title: Text("${trip["origin"]} → ${trip["destination"]}"),
                      subtitle: Text(
                        "Mode: ${trip["mode"]} • ${trip["time"]}\nPurpose: ${trip["purpose"]}",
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
                        itemBuilder: (context) => [
                          const PopupMenuItem(value: 'edit', child: Text("Edit")),
                          const PopupMenuItem(value: 'delete', child: Text("Delete")),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: 1,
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
