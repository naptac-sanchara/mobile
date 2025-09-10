import 'package:flutter/material.dart';

class TripFormScreen extends StatefulWidget {
  const TripFormScreen({super.key});

  @override
  State<TripFormScreen> createState() => _TripFormScreenState();
}

class _TripFormScreenState extends State<TripFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _originController = TextEditingController();
  final TextEditingController _destinationController = TextEditingController();
  final TextEditingController _startTimeController = TextEditingController();
  final TextEditingController _endTimeController = TextEditingController();
  final TextEditingController _purposeController = TextEditingController();

  // Travel type toggle state
  final List<bool> _travelTypeSelected = [true, false, false];
  final List<String> _travelTypes = ['Individual', 'Family', 'Group'];

  // Companion count
  int _companionCount = 0;
  final bool _showCompanionDetails = false;
  final List<Map<String, String>> _companionDetails = [];

  bool _isLoading = false;

  Future<void> _pickTime(
      BuildContext context, TextEditingController controller) async {
    final timeOfDay = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (timeOfDay != null) {
      final formatted = timeOfDay.format(context);
      controller.text = formatted;
    }
  }

  void _toggleTravelType(int index) {
    for (var i = 0; i < _travelTypeSelected.length; i++) {
      _travelTypeSelected[i] = i == index;
    }
    setState(() {});
  }

  void _incrementCompanions() {
    setState(() => _companionCount++);
  }

  void _decrementCompanions() {
    if (_companionCount > 0) {
      setState(() => _companionCount--);
    }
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

  void _submitTrip() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    await Future.delayed(const Duration(seconds: 2));
    setState(() => _isLoading = false);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final selectedTravelType = _travelTypes[
        _travelTypeSelected.indexWhere((element) => element)];

    return Scaffold(
      backgroundColor: const Color(0xFFF2F7FA),
      appBar: AppBar(
        title: const Text('New Trip'),
        backgroundColor: const Color(0xFF00B9F1),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              Card(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _originController,
                        decoration: const InputDecoration(
                          labelText: 'Origin',
                          prefixIcon: Icon(Icons.place),
                        ),
                        validator: (v) =>
                            v!.isEmpty ? 'Enter origin location' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _destinationController,
                        decoration: const InputDecoration(
                          labelText: 'Destination',
                          prefixIcon: Icon(Icons.flag),
                        ),
                        validator: (v) =>
                            v!.isEmpty ? 'Enter destination' : null,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _startTimeController,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'Start Time',
                          prefixIcon: Icon(Icons.access_time),
                        ),
                        onTap: () => _pickTime(context, _startTimeController),
                        validator: (v) =>
                            v!.isEmpty ? 'Select start time' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _endTimeController,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'End Time',
                          prefixIcon: Icon(Icons.access_time_filled),
                        ),
                        onTap: () => _pickTime(context, _endTimeController),
                        validator: (v) =>
                            v!.isEmpty ? 'Select end time' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _purposeController,
                        decoration: const InputDecoration(
                          labelText: 'Purpose',
                          prefixIcon: Icon(Icons.note),
                        ),
                        validator: (v) =>
                            v!.isEmpty ? 'Enter trip purpose' : null,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Travel Type',
                  style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[800],
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              ToggleButtons(
                isSelected: _travelTypeSelected,
                onPressed: _toggleTravelType,
                borderRadius: BorderRadius.circular(8),
                selectedColor: Colors.white,
                fillColor: const Color(0xFF00B9F1),
                color: Colors.black87,
                children: _travelTypes
                    .map((type) => Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          child: Text(type),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 16),
              Text('Companions: $_companionCount',
                  style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[800],
                      fontWeight: FontWeight.w600)),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: _decrementCompanions,
                    icon: const Icon(Icons.remove_circle_outline),
                    color: Colors.redAccent,
                  ),
                  const SizedBox(width: 12),
                  Text('$_companionCount',
                      style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 12),
                  IconButton(
                    onPressed: _incrementCompanions,
                    icon: const Icon(Icons.add_circle_outline),
                    color: const Color(0xFF00B9F1),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ExpansionTile(
                title: const Text('Add Companion Details (Optional)'),
                children: [
                  ...List.generate(
                      _companionDetails.length, _buildCompanionFields),
                  TextButton.icon(
                    onPressed: _addCompanionDetail,
                    icon: const Icon(Icons.group_add),
                    label: const Text('Add Another Companion'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: _submitTrip,
                child: Container(
                  alignment: Alignment.center,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 0, vertical: 16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF00B9F1), Color(0xFF002970)],
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white))
                      : const Text('Save Trip',
                          style: TextStyle(
                              color: Colors.white, fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
