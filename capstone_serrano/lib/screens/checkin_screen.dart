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
  bool isError = false;
  bool busy = false;

  @override
  void dispose() {
    codeController.dispose();
    super.dispose();
  }

  void setMessage(String text, {bool error = false}) {
    if (!mounted) return;
    setState(() {
      message = text;
      isError = error;
    });
  }

  void reload() {
    setState(() {
      future = db.getStudents();
    });
  }

  Future<void> checkIn() async {
    if (busy) return; // ignore double taps
    if (selected == null) {
      setMessage('Select your name first', error: true);
      return;
    }
    final code = codeController.text.trim();
    if (code.isEmpty) {
      setMessage('Enter or scan the session code', error: true);
      return;
    }

    setState(() => busy = true);
    try {
      final status = await db.checkSession(code);
      switch (status) {
        case SessionStatus.invalid:
          setMessage('Invalid session code', error: true);
          return;
        case SessionStatus.expired:
          setMessage(
              'This session has expired. Ask your teacher for a new code.',
              error: true);
          return;
        case SessionStatus.ended:
          setMessage('This session has ended. Ask your teacher for a new code.',
              error: true);
          return;
        case SessionStatus.valid:
          break;
      }
      await db.setPresent(selected!.id, true);
      setMessage('${selected!.name} marked present!');
    } catch (e) {
      setMessage(e.toString(), error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> scanQr() async {
    if (selected == null) {
      setMessage('Select your name first, then scan', error: true);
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
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
                    const SizedBox(height: 12),
                    Text(snapshot.error.toString(),
                        textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              );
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
                    onPressed: busy ? null : scanQr,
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
                  onPressed: busy ? null : checkIn,
                  child: busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Check In'),
                ),
                const SizedBox(height: 16),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    color: isError ? Colors.red.shade700 : null,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}