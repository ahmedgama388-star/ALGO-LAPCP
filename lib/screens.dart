import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'models.dart';
import 'store.dart';
import 'main.dart' show cyan, gold, navy, panel;

/// Lessons as swipeable pages. Last page: PDF + exam.
class CourseScreen extends StatefulWidget {
  final Course course;
  final Progress progress;
  const CourseScreen({super.key, required this.course, required this.progress});
  @override
  State<CourseScreen> createState() => _CourseScreenState();
}

class _CourseScreenState extends State<CourseScreen> {
  final _ctrl = PageController();
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final c = widget.course;
    final pages = c.lessons.length + 1;
    return Scaffold(
      appBar: AppBar(title: Text(c.title), actions: [
        IconButton(
          tooltip: 'Course PDF',
          icon: const Icon(Icons.picture_as_pdf_outlined),
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => PdfScreen(title: c.title, asset: c.pdf))),
        ),
      ]),
      body: Column(children: [
        LinearProgressIndicator(value: (_page + 1) / pages, color: cyan, backgroundColor: panel),
        Expanded(
          child: PageView.builder(
            controller: _ctrl,
            itemCount: pages,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, i) => Directionality(
              textDirection: c.rtl ? TextDirection.rtl : TextDirection.ltr,
              child: i < c.lessons.length
                  ? _LessonPage(lesson: c.lessons[i], n: i + 1, of: c.lessons.length)
                  : _ExamGate(course: c, progress: widget.progress),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            TextButton.icon(
              onPressed: _page == 0
                  ? null
                  : () => _ctrl.previousPage(
                      duration: const Duration(milliseconds: 250), curve: Curves.easeOut),
              icon: const Icon(Icons.arrow_back),
              label: Text(t('Back')),
            ),
            Text('${_page + 1} / $pages'),
            TextButton.icon(
              onPressed: _page == pages - 1
                  ? null
                  : () => _ctrl.nextPage(
                      duration: const Duration(milliseconds: 250), curve: Curves.easeOut),
              icon: const Icon(Icons.arrow_forward),
              label: Text(t('Next')),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _LessonPage extends StatelessWidget {
  final Lesson lesson;
  final int n, of;
  const _LessonPage({required this.lesson, required this.n, required this.of});

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [
        Text(isAr ? 'الدرس $n من $of' : 'Lesson $n of $of', style: const TextStyle(color: cyan)),
        const SizedBox(height: 6),
        Text(lesson.title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
        const SizedBox(height: 14),
        Text(lesson.body, style: const TextStyle(fontSize: 17, height: 1.5)),
        if (lesson.code.isNotEmpty) ...[
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: const Color(0xFF071427),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: gold.withOpacity(.5))),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: SelectableText(lesson.code,
                  textAlign: TextAlign.left,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 15, height: 1.5, color: gold)),
            ),
          ),
        ],
      ]);
}

class _ExamGate extends StatelessWidget {
  final Course course;
  final Progress progress;
  const _ExamGate({required this.course, required this.progress});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: progress,
        builder: (context, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(progress.passed(course.id) ? Icons.verified : Icons.quiz_outlined,
                  size: 72, color: gold),
              const SizedBox(height: 14),
              Text(progress.passed(course.id) ? t('Step passed') : t('Ready for the exam?'),
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(
                  isAr
                      ? '${course.questions.length > examSize ? examSize : course.questions.length} أسئلة: صح/خطأ واختيار من متعدد وتمارين.\nاحصل على $passMark% لفتح الخطوة التالية.'
                      : '${course.questions.length > examSize ? examSize : course.questions.length} questions: true/false, multiple choice and exercises.\nScore $passMark% to unlock the next step.',
                  textAlign: TextAlign.center),
              if (progress.best(course.id) > 0) ...[
                const SizedBox(height: 8),
                Text(isAr ? 'أفضل نتيجة: ${progress.best(course.id)}%' : 'Best score: ${progress.best(course.id)}%'),
              ],
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ExamScreen(course: course, progress: progress))),
                icon: const Icon(Icons.play_arrow),
                label: Text(progress.best(course.id) > 0 ? t('Retake exam') : t('Start exam')),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => PdfScreen(title: course.title, asset: course.pdf))),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(t('Open course PDF')),
              ),
            ]),
          ),
        ),
      );
}

class PdfScreen extends StatelessWidget {
  final String title, asset;
  const PdfScreen({super.key, required this.title, required this.asset});
  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: AppBar(title: Text(title)), body: SfPdfViewer.asset(asset));
}

class ExamScreen extends StatefulWidget {
  final Course course;
  final Progress progress;
  const ExamScreen({super.key, required this.course, required this.progress});
  @override
  State<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen> {
  late List<Question> _qs = _draw();
  List<Question> _draw() => ([...widget.course.questions]..shuffle()).take(examSize).toList();
  final _text = TextEditingController();
  final List<Question> _wrong = [];
  int _i = 0, _correct = 0;
  dynamic _given;
  bool _checked = false, _done = false;
  int _gained = 0;

  Question get q => _qs[_i];
  bool get _ok => q.check(_given);

  void _submit() {
    if (q.type == 'fill') _given = _text.text;
    if (_given == null || _given.toString().trim().isEmpty) return;
    final ok = q.check(_given);
    HapticFeedback.lightImpact();
    setState(() {
      _checked = true;
      if (ok) {
        _correct++;
      } else {
        _wrong.add(q);
      }
    });
  }

  Future<void> _next() async {
    if (_i < _qs.length - 1) {
      setState(() {
        _i++;
        _given = null;
        _checked = false;
        _text.clear();
      });
    } else {
      final g = await widget.progress.finishExam(widget.course.id, _correct, _qs.length);
      setState(() {
        _gained = g;
        _done = true;
      });
    }
  }

  void _retry() => setState(() {
        _qs = _draw();
        _i = 0;
        _correct = 0;
        _wrong.clear();
        _given = null;
        _checked = false;
        _done = false;
        _text.clear();
      });

  @override
  Widget build(BuildContext context) =>
      Scaffold(
          appBar: AppBar(title: Text(t('Exam'))),
          body: Directionality(
              textDirection: widget.course.rtl ? TextDirection.rtl : TextDirection.ltr,
              child: _done ? _result() : _question()));

  Widget _question() => ListView(padding: const EdgeInsets.all(20), children: [
        LinearProgressIndicator(
            value: (_i + (_checked ? 1 : 0)) / _qs.length, color: cyan, backgroundColor: panel),
        const SizedBox(height: 18),
        Text(isAr ? 'السؤال ${_i + 1} من ${_qs.length}' : 'Question ${_i + 1} of ${_qs.length}', style: const TextStyle(color: cyan)),
        const SizedBox(height: 8),
        Text(q.text,
            style: TextStyle(
                fontSize: 20,
                height: 1.4,
                fontFamily: q.text.contains('\n') ? 'monospace' : null)),
        const SizedBox(height: 20),
        if (q.type == 'tf') ...[
          _choice(t('True'), true),
          _choice(t('False'), false),
        ] else if (q.type == 'mcq')
          for (var k = 0; k < q.options.length; k++) _choice(q.options[k], k)
        else
          TextField(
            controller: _text,
            enabled: !_checked,
            decoration: InputDecoration(
                border: const OutlineInputBorder(), labelText: t('Your answer')),
            onSubmitted: (_) => _submit(),
          ),
        const SizedBox(height: 16),
        if (_checked)
          Card(
            color: _ok ? const Color(0xFF14532D) : const Color(0xFF5B1A1A),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_ok ? t('Correct') : t('Not quite'),
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 6),
                Text(q.why),
              ]),
            ),
          ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _checked ? _next : _submit,
          child: Text(_checked ? (_i == _qs.length - 1 ? t('Finish') : t('Next question')) : t('Check answer')),
        ),
      ]);

  Widget _choice(String label, dynamic value) {
    final selected = _given == value;
    final isAnswer = q.answer == value;
    Color border = selected ? cyan : Colors.white24;
    if (_checked && isAnswer) border = Colors.greenAccent;
    if (_checked && selected && !isAnswer) border = Colors.redAccent;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _checked ? null : () => setState(() => _given = value),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: selected ? panel : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border, width: 2)),
          child: Text(label, style: const TextStyle(fontSize: 17)),
        ),
      ),
    );
  }

  Widget _result() {
    final pct = (_correct * 100 / _qs.length).round();
    final pass = pct >= passMark;
    return ListView(padding: const EdgeInsets.all(24), children: [
      const SizedBox(height: 12),
      Icon(pass ? Icons.emoji_events : Icons.refresh, size: 80, color: pass ? gold : cyan),
      const SizedBox(height: 12),
      Text('$pct%',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 52, fontWeight: FontWeight.w800)),
      Text(isAr ? (pass ? 'تم اجتياز الخطوة. الخطوة التالية مفتوحة.' : 'تحتاج $passMark% للنجاح. راجع وأعد المحاولة.') : (pass ? 'Step passed. The next one is unlocked.' : 'You need $passMark% to pass. Review and retry.'),
          textAlign: TextAlign.center),
      const SizedBox(height: 8),
      Text(isAr ? '$_correct من ${_qs.length} صحيحة   +$_gained XP' : '$_correct of ${_qs.length} correct   +$_gained XP',
          textAlign: TextAlign.center, style: const TextStyle(color: gold)),
      if (_wrong.isNotEmpty) ...[
        const SizedBox(height: 24),
        Text(t('To review'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        for (final w in _wrong)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(w.text, style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text(w.why),
              ]),
            ),
          ),
      ],
      const SizedBox(height: 20),
      FilledButton(onPressed: _retry, child: Text(t('Retry exam'))),
      const SizedBox(height: 8),
      OutlinedButton(onPressed: () => Navigator.pop(context), child: Text(t('Back to course'))),
    ]);
  }
}
