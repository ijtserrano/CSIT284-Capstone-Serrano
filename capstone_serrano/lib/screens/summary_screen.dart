import 'package:material_ui/material_ui.dart';
import '../models/student.dart';
import '../services/firestore_service.dart';

class SummaryScreen extends StatelessWidget {
  const SummaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = FirestoreService();
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance Summary')),
      body: FutureBuilder<List<Student>>(
        future: db.getStudents(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final students = snapshot.data!;
          final total = students.length;
          final present = students.where((s) => s.isPresent).length;
          final absent = total - present;
          final ratio = total == 0 ? 0.0 : present / total;
          final percent = (ratio * 100).toStringAsFixed(0);

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('$percent%',
                      style: const TextStyle(
                          fontSize: 56, fontWeight: FontWeight.bold)),
                  const Text('Attendance rate',
                      style: TextStyle(fontSize: 16, color: Colors.grey)),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 14,
                      color: Colors.green,
                      backgroundColor: Colors.red.withValues(alpha: 0.25),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('$present of $total students present',
                      style: const TextStyle(fontSize: 16)),
                  const SizedBox(height: 24),
                  Text('Total: $total', style: const TextStyle(fontSize: 22)),
                  Text('Present: $present',
                      style:
                          const TextStyle(fontSize: 22, color: Colors.green)),
                  Text('Absent: $absent',
                      style: const TextStyle(fontSize: 22, color: Colors.red)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}