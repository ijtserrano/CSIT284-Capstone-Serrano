import 'dart:async';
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
  String? sessionId;
  DateTime? expiresAt;
  bool ended = false;
  bool loading = false;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    // Re-draw every second so the countdown updates.
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && code != null) setState(() {});
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Duration get remaining => expiresAt == null
      ? Duration.zero
      : expiresAt!.difference(DateTime.now());

  bool get isActive => code != null && !ended && remaining > Duration.zero;

  void showError(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          backgroundColor: Colors.red.shade700,
          duration: const Duration(seconds: 4),
        ),
      );
  }

  Future<void> start() async {
    if (loading) return;
    setState(() => loading = true);

    // Close the previous session first, so only one code works at a time.
    if (sessionId != null && isActive) {
      try {
        await db.endSession(sessionId!);
      } catch (_) {
        // Not critical: the old code will still expire by itself.
      }
    }

    final c = (1000 + Random().nextInt(9000)).toString();
    try {
      final id = await db.createSession(c);
      if (!mounted) return;
      setState(() {
        code = c;
        sessionId = id;
        ended = false;
        expiresAt = DateTime.now()
            .add(const Duration(minutes: FirestoreService.sessionMinutes));
      });
    } catch (e) {
      // The session was NOT saved, so don't show a QR code that won't work.
      showError('Could not start session: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> endNow() async {
    if (sessionId == null || loading) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('End this session?'),
        content: const Text('Students will no longer be able to check in '
            'with this code.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('End session',
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => loading = true);
    try {
      await db.endSession(sessionId!);
      if (mounted) setState(() => ended = true);
    } catch (e) {
      showError('Could not end session: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String formatRemaining() {
    final r = remaining;
    final m = r.inMinutes.toString().padLeft(2, '0');
    final s = (r.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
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
                  if (code != null && isActive) ...[
                    QrImageView(data: code!, size: 220),
                    const SizedBox(height: 12),
                    Text('Session code: $code',
                        style: const TextStyle(fontSize: 26)),
                    const SizedBox(height: 8),
                    Text('Expires in ${formatRemaining()}',
                        style: const TextStyle(fontSize: 18)),
                    const SizedBox(height: 4),
                    const Text('Students use this code to check in'),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: endNow,
                      icon: const Icon(Icons.stop_circle_outlined,
                          color: Colors.red),
                      label: const Text('End Session',
                          style: TextStyle(color: Colors.red)),
                    ),
                    const SizedBox(height: 12),
                  ] else if (code != null) ...[
                    Icon(
                      ended ? Icons.lock : Icons.timer_off,
                      size: 64,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      ended ? 'Session ended' : 'Session expired',
                      style: const TextStyle(fontSize: 22),
                    ),
                    const SizedBox(height: 4),
                    Text('Code $code no longer works'),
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