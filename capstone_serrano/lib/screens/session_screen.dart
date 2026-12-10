import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/firestore_service.dart';

class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key});

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  final db = FirestoreService();
  String? code;
  bool loading = false;

  Future<void> start() async {
    if (loading) return;
    setState(() => loading = true);
    final c = (1000 + Random().nextInt(9000)).toString();
    try {
      await db.createSession(c);
      if (!mounted) return;
      setState(() => code = c);
    } catch (e) {
      // The session was NOT saved, so don't show a QR code that won't work.
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Could not start session: $e'),
            backgroundColor: Colors.red.shade700,
            duration: const Duration(seconds: 4),
          ),
        );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Start Session')),
      body: Center(
        child: loading
            ? const CircularProgressIndicator()
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (code != null) ...[
                    QrImageView(data: code!, size: 220),
                    const SizedBox(height: 12),
                    Text('Session code: $code',
                        style: const TextStyle(fontSize: 26)),
                    const SizedBox(height: 8),
                    const Text('Students use this code to check in'),
                    const SizedBox(height: 16),
                  ],
                  ElevatedButton(
                    onPressed: start,
                    child: Text(
                        code == null ? 'Generate Session QR' : 'New Session'),
                  ),
                ],
              ),
      ),
    );
  }
}