import 'package:flutter/material.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'models.dart';
import 'store.dart';
import 'screens.dart';

const navy = Color(0xFF0B1F3F);
const panel = Color(0xFF14315F);
const cyan = Color(0xFF2EC4E6);
const gold = Color(0xFFE3B964);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final progress = await Progress.load();
  final courses = await loadCourses();
  runApp(App(progress: progress, courses: courses));
}

class App extends StatelessWidget {
  final Progress progress;
  final List<Course> courses;
  const App({super.key, required this.progress, required this.courses});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'ALGO/LAPCP',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: navy,
          colorScheme: const ColorScheme.dark(
              primary: cyan, secondary: gold, surface: panel),
          cardTheme: CardThemeData(
              color: panel,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
          appBarTheme: const AppBarTheme(backgroundColor: navy, elevation: 0),
        ),
        home: Home(progress: progress, courses: courses),
      );
}

IconData iconFor(String k) => const {
      'lightbulb': Icons.lightbulb_outline,
      'data': Icons.data_object,
      'branch': Icons.call_split,
      'loop': Icons.loop,
      'grid': Icons.grid_view,
      'func': Icons.functions,
      'code': Icons.terminal,
      'chart': Icons.bar_chart,
    }[k] ??
    Icons.school;

class Home extends StatelessWidget {
  final Progress progress;
  final List<Course> courses;
  const Home({super.key, required this.progress, required this.courses});

  @override
  Widget build(BuildContext context) {
    final ids = courses.map((c) => c.id).toList();
    return ListenableBuilder(
      listenable: progress,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Row(children: [
            Image.asset('assets/icon.png', width: 32, height: 32),
            const SizedBox(width: 10),
            const Text('ALGO/LAPCP', style: TextStyle(fontWeight: FontWeight.w700)),
          ]),
          actions: [
            IconButton(
              tooltip: 'About',
              icon: const Icon(Icons.info_outline),
              onPressed: () => showAboutDialog(
                  context: context,
                  applicationName: 'ALGO/LAPCP',
                  children: const [Text('Developer: Ahmed AZIBI\nENSH - BLIDA')]),
            ),
            IconButton(
              tooltip: 'Reset progress',
              icon: const Icon(Icons.restart_alt),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('Reset all progress?'),
                    content: const Text('Scores, XP and streak will be erased.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                      TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Reset')),
                    ],
                  ),
                );
                if (ok == true) progress.reset();
              },
            ),
          ],
        ),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(children: [
                CircularPercentIndicator(
                  radius: 44,
                  lineWidth: 9,
                  percent: progress.overall(ids),
                  progressColor: cyan,
                  backgroundColor: navy,
                  circularStrokeCap: CircularStrokeCap.round,
                  center: Text('${(progress.overall(ids) * 100).round()}%',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${ids.where(progress.passed).length} of ${ids.length} steps passed',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    Row(children: [
                      const Icon(Icons.bolt, color: gold, size: 20),
                      Text(' ${progress.xp} XP   '),
                      const Icon(Icons.local_fire_department, color: Colors.orangeAccent, size: 20),
                      Text(' ${progress.streak} day streak'),
                    ]),
                  ]),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < courses.length; i++) ...[
            if (i == 0 || courses[i].module != courses[i - 1].module)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                child: Text(courses[i].module,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: gold)),
              ),
            _StepTile(
              index: i,
              course: courses[i],
              // each module starts open; inside a module, pass the previous exam first
              open: i == 0 ||
                  courses[i].module != courses[i - 1].module ||
                  progress.passed(courses[i - 1].id),
              best: progress.best(courses[i].id),
              passed: progress.passed(courses[i].id),
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => CourseScreen(course: courses[i], progress: progress))),
            ),
          ],
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 20, 4, 8),
            child: Text('Next goals',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: gold)),
          ),
          const Card(
            child: ListTile(
              leading: Icon(Icons.workspace_premium, color: cyan),
              title: Text('Python Institute certification'),
              subtitle: Text('Finish the Python step, then practise for the exam.'),
            ),
          ),
          const SizedBox(height: 10),
          const Card(
            child: ListTile(
              leading: Icon(Icons.workspace_premium, color: cyan),
              title: Text('IBM Data Science Certificate'),
              subtitle: Text('Statistics and Python are the base for this path.'),
            ),
          ),
          const SizedBox(height: 24),
        ]),
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  final int index, best;
  final Course course;
  final bool open, passed;
  final VoidCallback onTap;
  const _StepTile(
      {required this.index,
      required this.course,
      required this.open,
      required this.best,
      required this.passed,
      required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Card(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            enabled: open,
            onTap: open
                ? onTap
                : () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text('Score $passMark% on the previous exam to unlock this step.'))),
            leading: CircleAvatar(
              backgroundColor: passed ? gold : navy,
              child: Icon(open ? iconFor(course.icon) : Icons.lock_outline,
                  color: passed ? navy : cyan),
            ),
            title: Text('Step ${index + 1}: ${course.title}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(open
                  ? (best > 0 ? '${course.summary}  Best: $best%' : course.summary)
                  : 'Locked'),
            ),
            trailing: passed ? const Icon(Icons.verified, color: gold) : const Icon(Icons.chevron_right),
          ),
        ),
      );
}
