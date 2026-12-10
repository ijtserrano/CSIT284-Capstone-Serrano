import 'package:material_ui/material_ui.dart';
import '../models/student.dart';
import '../services/firestore_service.dart';
import 'detail_screen.dart';
import 'summary_screen.dart';
import 'session_screen.dart';
import 'welcome_screen.dart';
import '../services/auth_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final db = FirestoreService();
  late Future<List<Student>> future = db.getStudents();

  // Search + filter state
  final searchController = TextEditingController();
  String query = '';
  String filter = 'All'; // All | Present | Absent

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void refresh() {
    setState(() {
      future = db.getStudents();
    });
  }

  List<Student> applyFilters(List<Student> all) {
    return all.where((s) {
      final matchesName = s.name.toLowerCase().contains(query.toLowerCase());
      final matchesStatus = filter == 'All' ||
          (filter == 'Present' && s.isPresent) ||
          (filter == 'Absent' && !s.isPresent);
      return matchesName && matchesStatus;
    }).toList();
  }

  // ---- Messages -----------------------------------------------------

  void showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          backgroundColor: Colors.red.shade700,
          duration: const Duration(seconds: 4),
        ),
      );
  }

  /// Runs a database action. Shows [success] if it works, or a red
  /// error message if it fails. Always refreshes the list afterwards
  /// so the screen matches what is really saved.
  Future<void> run(Future<void> Function() action, {String? success}) async {
    try {
      await action();
      if (success != null) showMessage(success);
    } catch (e) {
      showError(e);
    }
    if (mounted) refresh();
  }

  // ---- Actions ------------------------------------------------------

  void logout() {
    AuthService.instance.signOut();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  Future<void> confirmDelete(Student s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete student?'),
        content: Text('Are you sure you want to delete ${s.name}? '
            'This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await run(() => db.deleteStudent(s.id), success: 'Student deleted');
    }
  }

  // NEW CLASS: set every present student back to absent
  Future<void> newClass() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Start a new class?'),
        content: const Text(
            'This marks every student as Absent so the next class starts fresh.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    await run(() async {
      final students = await db.getStudents();
      await Future.wait([
        for (final s in students)
          if (s.isPresent) db.setPresent(s.id, false),
      ]);
    }, success: 'All students reset to absent');
  }

  void showNameDialog({Student? student}) {
    final controller = TextEditingController(text: student?.name ?? '');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(student == null ? 'Add Student' : 'Edit Student'),
        content: TextField(controller: controller),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(context);
              if (student == null) {
                await run(() => db.addStudent(name), success: 'Student added');
              } else {
                await run(() => db.updateName(student.id, name),
                    success: 'Student updated');
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // ---- UI -----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance Checker'),
        actions: [
          IconButton(
            icon: const Icon(Icons.restart_alt),
            tooltip: 'New Class (reset)',
            onPressed: newClass,
          ),
          IconButton(
            icon: const Icon(Icons.qr_code),
            tooltip: 'Start Session',
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SessionScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            tooltip: 'Summary',
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SummaryScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Log out',
            onPressed: logout,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showNameDialog(),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: 'Search student',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          searchController.clear();
                          setState(() => query = '');
                        },
                      ),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (v) => setState(() => query = v),
            ),
          ),
          // Filter chips
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                for (final f in ['All', 'Present', 'Absent'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f),
                      selected: filter == f,
                      onSelected: (_) => setState(() => filter = f),
                    ),
                  ),
              ],
            ),
          ),
          // Student list
          Expanded(
            child: FutureBuilder<List<Student>>(
              future: future,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.cloud_off,
                              size: 48, color: Colors.grey),
                          const SizedBox(height: 12),
                          Text(
                            snapshot.error.toString(),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: refresh,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final all = snapshot.data!;
                if (all.isEmpty) {
                  return const Center(child: Text('No students yet'));
                }
                final students = applyFilters(all);
                if (students.isEmpty) {
                  return const Center(child: Text('No matching students'));
                }
                return ListView(
                  children: [
                    for (var s in students)
                      ListTile(
                        tileColor: s.isPresent
                            ? Colors.green.withValues(alpha: 0.08)
                            : Colors.red.withValues(alpha: 0.06),
                        leading: Checkbox(
                          value: s.isPresent,
                          activeColor: Colors.green,
                          onChanged: (v) =>
                              run(() => db.setPresent(s.id, v ?? false)),
                        ),
                        title: Text(s.name),
                        subtitle: Row(
                          children: [
                            Icon(
                              s.isPresent
                                  ? Icons.check_circle
                                  : Icons.cancel,
                              size: 16,
                              color: s.isPresent ? Colors.green : Colors.red,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              s.isPresent ? 'Present' : 'Absent',
                              style: TextStyle(
                                color: s.isPresent
                                    ? Colors.green.shade700
                                    : Colors.red.shade700,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => DetailScreen(s.name)),
                          );
                        },
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: () => showNameDialog(student: s),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete),
                              onPressed: () => confirmDelete(s),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}