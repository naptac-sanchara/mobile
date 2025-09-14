import 'package:flutter/material.dart';

class TripFormScreen extends StatefulWidget {
  const TripFormScreen({super.key});

  @override
  State<TripFormScreen> createState() => _TripFormScreenState();
}

class _TripFormScreenState extends State<TripFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _startPlaceController = TextEditingController();
  final TextEditingController _endPlaceController = TextEditingController();
  final TextEditingController _purposeController = TextEditingController();

  DateTime? _startTime;
  DateTime? _endTime;

  final List<bool> _travelTypeSelected = [true, false, false];
  final List<String> _travelTypes = ['Individual', 'Family', 'Group'];
  final List<Map<String, String>> _companionDetails = [];

  String get selectedTravelType =>
      _travelTypes[_travelTypeSelected.indexWhere((e) => e)];

  void _toggleTravelType(int index) {
    for (var i = 0; i < _travelTypeSelected.length; i++) {
      _travelTypeSelected[i] = i == index;
    }
    setState(() {});
  }

  void _addCompanionDetail() {
    _companionDetails.add({'name': '', 'age': '', 'relation': ''});
    setState(() {});
  }

  Widget _buildCompanionFields(int index) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          TextFormField(
            decoration: InputDecoration(
              labelText: 'Companion ${index + 1} Name',
              prefixIcon: const Icon(Icons.person),
            ),
            onChanged: (v) => _companionDetails[index]['name'] = v,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  decoration: const InputDecoration(
                    labelText: 'Age',
                    prefixIcon: Icon(Icons.calendar_today),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (v) => _companionDetails[index]['age'] = v,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextFormField(
                  decoration: const InputDecoration(
                    labelText: 'Relation',
                    prefixIcon: Icon(Icons.family_restroom),
                  ),
                  onChanged: (v) => _companionDetails[index]['relation'] = v,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _pickDateTime(bool isStart) async {
    DateTime now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 1),
    );
    if (date == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time == null) return;

    final dateTime = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    setState(() {
      if (isStart) {
        _startTime = dateTime;
      } else {
        _endTime = dateTime;
      }
    });
  }

  void _submitTrip() {
    if (!_formKey.currentState!.validate()) return;
    if (_startTime == null || _endTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select start and end time")),
      );
      return;
    }

    final payload = {
      'startTime': _startTime!.toIso8601String(),
      'endTime': _endTime!.toIso8601String(),
      'startPlace': _startPlaceController.text,
      'endPlace': _endPlaceController.text,
      'purpose': _purposeController.text,
      'travelType': selectedTravelType,
      'companions': _companionDetails,
    };

    debugPrint("📦 Trip form submitted: $payload");
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Trip Form')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              // Start Time
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text("Start Time"),
                subtitle: Text(
                  _startTime != null
                      ? _startTime.toString()
                      : "Select start time",
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.calendar_today),
                  onPressed: () => _pickDateTime(true),
                ),
              ),
              const SizedBox(height: 8),

              // End Time
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text("End Time"),
                subtitle: Text(
                  _endTime != null ? _endTime.toString() : "Select end time",
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.calendar_today),
                  onPressed: () => _pickDateTime(false),
                ),
              ),
              const SizedBox(height: 16),

              // Start Place
              TextFormField(
                controller: _startPlaceController,
                decoration: const InputDecoration(
                  labelText: 'Start Place',
                  prefixIcon: Icon(Icons.location_on),
                ),
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),

              // End Place
              TextFormField(
                controller: _endPlaceController,
                decoration: const InputDecoration(
                  labelText: 'End Place',
                  prefixIcon: Icon(Icons.location_on),
                ),
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),

              // Purpose
              TextFormField(
                controller: _purposeController,
                decoration: const InputDecoration(
                  labelText: 'Purpose of Trip',
                  prefixIcon: Icon(Icons.edit),
                ),
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),

              const SizedBox(height: 16),
              const Text("Travel Type"),
              ToggleButtons(
                isSelected: _travelTypeSelected,
                onPressed: _toggleTravelType,
                children: _travelTypes
                    .map(
                      (e) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(e),
                      ),
                    )
                    .toList(),
              ),

              const SizedBox(height: 16),
              Row(
                children: [
                  const Text("Companions:"),
                  IconButton(
                    icon: const Icon(Icons.remove),
                    onPressed: () {
                      if (_companionDetails.isNotEmpty) {
                        _companionDetails.removeLast();
                        setState(() {});
                      }
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: _addCompanionDetail,
                  ),
                ],
              ),

              ...List.generate(_companionDetails.length, _buildCompanionFields),

              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _submitTrip,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3674B5),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text(
                  'Confirm Trip',
                  style: TextStyle(fontSize: 16, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
