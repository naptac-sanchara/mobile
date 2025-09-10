import 'package:flutter/material.dart';

class CompanionFormScreen extends StatefulWidget {
  const CompanionFormScreen({super.key});

  @override
  State<CompanionFormScreen> createState() => _CompanionFormScreenState();
}

class _CompanionFormScreenState extends State<CompanionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _relationController = TextEditingController();

  bool isLoading = false;

  void _submitCompanion() async {
    if (_formKey.currentState!.validate()) {
      setState(() => isLoading = true);

      // TODO: Replace with actual API call to save companion
      await Future.delayed(const Duration(seconds: 2));

      setState(() => isLoading = false);
      Navigator.pop(context); // Return to trip form or dashboard
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text("Add Companion"),
        backgroundColor: const Color(0xFF4A90E2),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: "Name"),
                validator: (value) =>
                    value!.isEmpty ? "Enter companion's name" : null,
              ),
              TextFormField(
                controller: _ageController,
                decoration: const InputDecoration(labelText: "Age"),
                keyboardType: TextInputType.number,
                validator: (value) =>
                    value!.isEmpty ? "Enter age" : null,
              ),
              TextFormField(
                controller: _relationController,
                decoration: const InputDecoration(labelText: "Relation"),
                validator: (value) =>
                    value!.isEmpty ? "Enter relation to user" : null,
              ),
              const SizedBox(height: 30),
              isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: _submitCompanion,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4A90E2),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 40, vertical: 12),
                      ),
                      child: const Text("Save Companion",
                          style: TextStyle(fontSize: 16)),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
