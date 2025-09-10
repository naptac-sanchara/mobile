import 'package:flutter/material.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F7FA),
      appBar: AppBar(
        title: const Text("Admin Dashboard"),
        backgroundColor: const Color(0xFF002970),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: ListView(
          children: [
            const Text("Welcome, NATPAC Scientist 👩‍🔬",
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF002970))),
            const SizedBox(height: 20),
            _buildStatCard("Total Trips Logged", "1,248", Icons.timeline),
            _buildStatCard("Modes Used", "Bus, Train, Walk", Icons.directions),
            _buildStatCard("Consent Rate", "92%", Icons.verified_user),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: () {
                // TODO: Navigate to export screen
              },
              icon: const Icon(Icons.download),
              label: const Text("Export Trip Data"),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00B9F1),
                padding:
                    const EdgeInsets.symmetric(horizontal: 30, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon) {
    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF00B9F1),
          child: Icon(icon, color: Colors.white),
        ),
        title: Text(title,
            style: const TextStyle(
                fontWeight: FontWeight.w600, color: Color(0xFF002970))),
        subtitle: Text(value,
            style: const TextStyle(fontSize: 16, color: Color(0xFF444444))),
      ),
    );
  }
}
