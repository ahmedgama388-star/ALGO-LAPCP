import 'dart:convert';
import 'package:flutter/services.dart';

/// Set at build time: flutter build apk --dart-define=APP_LANG=en  (or ar)
const forcedLang = String.fromEnvironment('APP_LANG');
String uiLang = forcedLang.isEmpty ? 'en' : forcedLang;
bool get isAr => uiLang == 'ar';

const _ar = {
  'Back': 'السابق', 'Next': 'التالي', 'Step passed': 'تم اجتياز الخطوة',
  'Ready for the exam?': 'جاهز للامتحان؟', 'Retake exam': 'أعد الامتحان',
  'Start exam': 'ابدأ الامتحان', 'Open course PDF': 'افتح ملف PDF للدرس',
  'Exam': 'الامتحان', 'Your answer': 'إجابتك', 'To review': 'للمراجعة',
  'Retry exam': 'أعد الامتحان', 'Back to course': 'العودة إلى الدرس',
  'Check answer': 'تحقق من الإجابة', 'Next question': 'السؤال التالي',
  'Finish': 'إنهاء', 'Correct': 'صحيح', 'Not quite': 'ليس تماماً',
  'True': 'صحيح', 'False': 'خطأ', 'About': 'حول', 'Reset progress': 'مسح التقدم',
  'Reset all progress?': 'مسح كل التقدم؟',
  'Scores, XP and streak will be erased.': 'سيتم مسح النتائج ونقاط XP والسلسلة اليومية.',
  'Cancel': 'إلغاء', 'Reset': 'مسح', 'Locked': 'مقفل', 'Next goals': 'الأهداف القادمة',
  'Python Institute certification': 'شهادة Python Institute',
  'Finish the Python step, then practise for the exam.': 'أكمل خطوات Python ثم تدرّب للامتحان.',
  'IBM Data Science Certificate': 'شهادة IBM Data Science',
  'Statistics and Python are the base for this path.': 'الإحصاء وPython هما أساس هذا المسار.',
};
String t(String en) => isAr ? (_ar[en] ?? en) : en;

class Lesson {
  final String title, body, code;
  Lesson(Map<String, dynamic> j)
      : title = j['title'],
        body = j['body'],
        code = j['code'] ?? '';
}

class Question {
  final String type, text, why; // type: tf | mcq | fill
  final List<String> options;
  final dynamic answer;
  Question(Map<String, dynamic> j)
      : type = j['type'],
        text = j['q'],
        why = j['why'],
        options = List<String>.from(j['options'] ?? const []),
        answer = j['answer'];

  /// [given] is bool (tf), int (mcq) or String (fill).
  bool check(dynamic given) {
    if (given == null) return false;
    if (type == 'fill') {
      final ok = (answer as List).map((e) => e.toString().trim().toLowerCase());
      return ok.contains(given.toString().trim().toLowerCase());
    }
    return given == answer;
  }
}

class Course {
  final String id, title, summary, icon, module, stage;
  final bool rtl;
  final List<Lesson> lessons;
  final List<Question> questions;
  Course(Map<String, dynamic> j, {this.rtl = false})
      : id = j['id'],
        title = j['title'],
        summary = j['summary'],
        icon = j['icon'],
        module = j['module'] ?? 'Course',
        stage = j['stage'] ?? '',
        lessons = (j['lessons'] as List).map((e) => Lesson(e)).toList(),
        questions = (j['questions'] as List).map((e) => Question(e)).toList();
  String get pdf => 'assets/pdfs/${rtl ? 'ar' : 'en'}_$id.pdf';
}

/// English is the full list. Arabic replaces a course when it has an Arabic
/// version (same id), otherwise the English one is shown.
Future<List<Course>> loadCourses(String lang) async {
  final en = (jsonDecode(await rootBundle.loadString('assets/courses_en.json')) as List)
      .map((e) => Course(e))
      .toList();
  if (lang != 'ar') return en;
  final ar = {
    for (final e in jsonDecode(await rootBundle.loadString('assets/courses_ar.json')) as List)
      e['id'] as String: Course(e, rtl: true)
  };
  return en.map((c) => ar[c.id] ?? c).toList();
}
