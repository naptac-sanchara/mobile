import 'package:flutter/material.dart';
import '../widgets/bottom_nav_bar.dart';

class CompanionListScreen extends StatelessWidget {
  const CompanionListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, String>> companions = [
      {"name": "Ravi", "age": "32", "relation": "Colleague"},
      {"name": "Meena", "age": "28", "relation": "Sister"},
      {"name": "Arjun", "age": "25", "relation": "Friend"},
      {"name": "Priya", "age": "30", "relation": "Cousin"},
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF2F7FA), // light background
      appBar: AppBar(
        title: const Text(
          "Companions",
          style: TextStyle(
            color: Color(0xFF333446), // heading gray
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(
          color: Color(0xFF333446), // back arrow gray
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: companions.isEmpty
            ? const Center(
                child: Text(
                  "No companion details provided",
                  style: TextStyle(fontSize: 16, color: Color(0xFF666666)),
                ),
              )
            : ListView.builder(
                itemCount: companions.length,
                itemBuilder: (context, index) {
                  final companion = companions[index];
                  return Card(
                    color: Colors.white, // pure white
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(
                        color: Color(0xFFDDDDDD), // subtle gray border
                        width: 1,
                      ),
                    ),
                    elevation: 0, // remove pinkish shadow
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: ListTile(
                      leading: const Icon(
                        Icons.person,
                        color: Color(0xFF3674B5), // blue icon
                      ),
                      title: Text(
                        companion["name"] ?? "",
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF002970),
                        ),
                      ),
                      subtitle: Text(
                        "Age: ${companion["age"]} • Relation: ${companion["relation"]}",
                        style: const TextStyle(color: Color(0xFF444444)),
                      ),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete,
                          color: Color(0xFF666666), // gray delete
                        ),
                        onPressed: () {
                          // TODO: Delete companion from backend
                        },
                      ),
                    ),
                  );
                },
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
