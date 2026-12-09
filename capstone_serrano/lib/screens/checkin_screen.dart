import 'package:material_ui/material_ui.dart';
import '../models/student.dart';
import '../services/firestore_service.dart';
import 'scan_screen.dart';

class CheckInScreen extends StatefulWidget {
  const CheckInScreen({super.key});

  @override
  State<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends State<CheckInScreen> {
  final db = FirestoreService();
  final codeController = TextEditingController();
  late Future<List<Student>> future = db.getStudents();
  Student? selected;
  String message = '';

  @override
  void dispose() {
    codeController.dispose();
    super.dispose();
  }

  Future<void> checkIn() async {
    if (selected == null) {
      setState(() => message = 'Select your name first');
      return;
    }
    final ok = await db.sessionExists(codeController.text.trim());
    if (!ok) {
      setState(() => message = 'Invalid session code');
      return;
    }
    await db.setPresent(selected!.id, true);
    setState(() => message = '${selected!.name} marked present!');
  }

  Future<void> scanQr() async {
    if (selected == null) {
      setState(() => message = 'Select your name first, then scan');
      return;
    }
    final code = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const ScanScreen()),
    );
    if (code == null || !mounted) return;
    codeController.text = code;
    await checkIn();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Student Check-in')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: FutureBuilder<List<Student>>(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: Text('Error: ${snapshot.error}'));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return Column(
              children: [
                DropdownButton<Student>(
                  isExpanded: true,
                  hint: const Text('Select your name'),
                  value: selected,
                  items: [
                    for (var s in snapshot.data!)
                      DropdownMenuItem(value: s, child: Text(s.name)),
                  ],
                  onChanged: (s) => setState(() => selected = s),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: scanQr,
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('Scan QR Code'),
                  ),
                ),
                const SizedBox(height: 8),
                const Text('or enter the code manually'),
                TextField(
                  controller: codeController,
                  decoration: const InputDecoration(labelText: 'Session code'),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                    onPressed: checkIn, child: const Text('Check In')),
                const SizedBox(height: 16),
                Text(message, style: const TextStyle(fontSize: 18)),
              ],
            );
          },
        ),
      ),
    );
  }
}