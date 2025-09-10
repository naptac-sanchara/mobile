import 'package:flutter/material.dart';
import '../widgets/bottom_nav_bar.dart';

class CompanionListScreen extends StatelessWidget {
  const CompanionListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Simulated data from trip submission
    final String travelType = "Family";
    final int companionCount = 2;

    final List<Map<String, String>> companions = [
      {"name": "Ravi", "age": "32", "relation": "Colleague"},
      {"name": "Meena", "age": "28", "relation": "Sister"},
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF2F7FA),
      appBar: AppBar(
        title: const Text("Companions"),
        backgroundColor: const Color(0xFF00B9F1),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("You traveled with $companionCount companions ($travelType)",
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF002970))),
            const SizedBox(height: 20),
            companions.isEmpty
                ? const Center(
                    child: Text(
                      "No companion details provided",
                      style: TextStyle(fontSize: 16, color: Color(0xFF666666)),
                    ),
                  )
                : Expanded(
                    child: ListView.builder(
                      itemCount: companions.length,
                      itemBuilder: (context, index) {
                        final companion = companions[index];
                        return Card(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          elevation: 2,
                          margin: const EdgeInsets.symmetric(vertical: 8),
                          child: ListTile(
                            leading: const Icon(Icons.person,
                                color: Color(0xFF00B9F1)),
                            title: Text(
                              companion["name"] ?? "",
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF002970)),
                            ),
                            subtitle: Text(
                              "Age: ${companion["age"]} • Relation: ${companion["relation"]}",
                              style:
                                  const TextStyle(color: Color(0xFF444444)),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete),
                              onPressed: () {
                                // TODO: Delete companion from backend
                              },
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: 2,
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
