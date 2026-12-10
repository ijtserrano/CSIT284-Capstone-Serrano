import 'package:material_ui/material_ui.dart';
import '../models/student.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import 'detail_screen.dart';
import 'session_screen.dart';
import 'summary_screen.dart';
import 'welcome_screen.dart';

const _titleStyle = TextStyle(fontSize: 18, fontWeight: FontWeight.bold);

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
        SnackBar(content: Text(text), duration: const Duration(seconds: 2)),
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
  /// error message if it fails. Always refreshes the list afterwards.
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

  Future<void> go(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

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

  // ---- Layout -------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 900;
      return Scaffold(
        drawer: wide
            ? null
            : Drawer(
                backgroundColor: AppColors.navy,
                child: SafeArea(child: sidebar(inDrawer: true)),
              ),
        body: SafeArea(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (wide) SizedBox(width: 96, child: sidebar()),
              Expanded(child: content(wide)),
            ],
          ),
        ),
      );
    });
  }

  Widget sidebar({bool inDrawer = false}) {
    void tap(VoidCallback action) {
      if (inDrawer) Navigator.pop(context);
      action();
    }

    return Container(
      color: AppColors.navy,
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Icon(Icons.school, color: Colors.white, size: 32),
          const SizedBox(height: 24),
          navItem(Icons.dashboard_rounded, 'Dashboard', () => tap(() {}),
              selected: true),
          navItem(Icons.qr_code_2, 'Session',
              () => tap(() async {
                    await go(const SessionScreen());
                    refresh();
                  })),
          navItem(Icons.bar_chart, 'Summary',
              () => tap(() => go(const SummaryScreen()))),
          navItem(Icons.restart_alt, 'New Class', () => tap(newClass)),
          const Spacer(),
          navItem(Icons.logout, 'Log out', () => tap(logout)),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget navItem(IconData icon, String label, VoidCallback onTap,
      {bool selected = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.indigo : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 24),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget content(bool wide) {
    return Column(
      children: [
        header(wide),
        Expanded(
          child: FutureBuilder<List<Student>>(
            future: future,
            builder: (context, snapshot) {
              if (snapshot.hasError) return errorView(snapshot.error!);
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final students = snapshot.data!;
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    statCards(students),
                    const SizedBox(height: 24),
                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: studentsPanel(students)),
                          const SizedBox(width: 24),
                          Expanded(flex: 2, child: sidePanel()),
                        ],
                      )
                    else ...[
                      sidePanel(),
                      const SizedBox(height: 24),
                      studentsPanel(students),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget errorView(Object error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            Text(error.toString(), textAlign: TextAlign.center),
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

  Widget header(bool wide) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    final now = DateTime.now();
    final dateText =
        '${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]} ${now.year}';
    final email = AuthService.instance.email ?? 'Teacher';

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
      child: Row(
        children: [
          if (!wide)
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.menu),
                onPressed: () => Scaffold.of(ctx).openDrawer(),
              ),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Attendance Checker',
                    style: TextStyle(color: Colors.black54)),
                const SizedBox(height: 2),
                Text(
                  dateText,
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.navy),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: refresh,
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            backgroundColor: AppColors.indigo,
            child: Text(
              email.substring(0, 1).toUpperCase(),
              style: const TextStyle(color: Colors.white),
            ),
          ),
          if (wide) ...[
            const SizedBox(width: 8),
            Text(email, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ],
      ),
    );
  }

  Widget statCards(List<Student> students) {
    final total = students.length;
    final present = students.where((s) => s.isPresent).length;
    final absent = total - present;
    final ratio = total == 0 ? 0.0 : present / total;

    final cards = [
      StatCard(
        label: 'Total students',
        value: '$total',
        icon: Icons.groups,
        colors: const [Color(0xFF1B1B7A), Color(0xFF3A3FB8)],
      ),
      StatCard(
        label: 'Present',
        value: '$present',
        icon: Icons.check_circle_outline,
        colors: const [Color(0xFF1F7A5C), AppColors.present],
      ),
      StatCard(
        label: 'Absent',
        value: '$absent',
        icon: Icons.highlight_off,
        colors: const [Color(0xFFB23A48), AppColors.absent],
      ),
      StatCard(
        label: 'Attendance rate',
        value: '${(ratio * 100).round()}%',
        icon: Icons.pie_chart_outline,
        colors: const [AppColors.indigo, Color(0xFF7A84E8)],
        progress: ratio,
      ),
    ];

    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth >= 700 ? 4 : 2;
      final w = (c.maxWidth - 16 * (cols - 1)) / cols;
      return Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [for (final card in cards) SizedBox(width: w, child: card)],
      );
    });
  }

  Widget card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.indigo.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget studentsPanel(List<Student> all) {
    final students = applyFilters(all);
    return card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(child: Text('Students', style: _titleStyle)),
              Text('${students.length} of ${all.length}',
                  style: const TextStyle(color: Colors.black54)),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: () => showNameDialog(),
                icon: const Icon(Icons.add),
                label: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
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
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              isDense: true,
            ),
            onChanged: (v) => setState(() => query = v),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final f in ['All', 'Present', 'Absent'])
                ChoiceChip(
                  label: Text(f),
                  selected: filter == f,
                  onSelected: (_) => setState(() => filter = f),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (all.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: Text('No students yet. Tap Add to create one.')),
            )
          else if (students.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: Text('No matching students')),
            )
          else
            for (final s in students) studentTile(s),
        ],
      ),
    );
  }

  Widget studentTile(Student s) {
    final color = s.isPresent ? AppColors.present : AppColors.absent;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onTap: () => go(DetailScreen(s.name)),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Text(
            initials(s.name),
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Row(
          children: [
            Icon(s.isPresent ? Icons.check_circle : Icons.cancel,
                size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              s.isPresent ? 'Present' : 'Absent',
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Switch(
              value: s.isPresent,
              activeTrackColor: AppColors.present,
              onChanged: (v) => run(() => db.setPresent(s.id, v)),
            ),
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'edit') {
                  showNameDialog(student: s);
                } else {
                  confirmDelete(s);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget sidePanel() {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.indigo, AppColors.indigoDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.qr_code_2, color: Colors.white70),
                  SizedBox(width: 8),
                  Text('Class session',
                      style: TextStyle(color: Colors.white70)),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Ready to take attendance?',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Generate a QR code and students scan it to check in. '
                'Codes expire after ${FirestoreService.sessionMinutes} minutes.',
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.indigoDark,
                ),
                onPressed: () async {
                  await go(const SessionScreen());
                  refresh();
                },
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start session'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Quick actions', style: _titleStyle),
              const SizedBox(height: 8),
              action(Icons.person_add_alt_1, 'Add student',
                  () => showNameDialog()),
              action(Icons.restart_alt, 'New class (reset)', newClass),
              action(Icons.bar_chart, 'View summary',
                  () => go(const SummaryScreen())),
            ],
          ),
        ),
      ],
    );
  }

  Widget action(IconData icon, String label, VoidCallback onTap) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.indigo.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColors.indigo),
      ),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: const Icon(Icons.chevron_right),
    );
  }
}

String initials(String name) {
  final parts =
      name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  final first = parts.first[0];
  final second = parts.length > 1 ? parts.last[0] : '';
  return (first + second).toUpperCase();
}

class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final List<Color> colors;
  final double? progress;

  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.colors,
    this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: const TextStyle(
                color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Colors.white70)),
          if (progress != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                color: Colors.white,
                backgroundColor: Colors.white.withValues(alpha: 0.25),
              ),
            ),
          ],
        ],
      ),
    );
  }
}