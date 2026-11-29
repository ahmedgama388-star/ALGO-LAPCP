import 'dart:convert';
import 'package:flutter/services.dart';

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
  final String id, title, summary, icon, module;
  final List<Lesson> lessons;
  final List<Question> questions;
  Course(Map<String, dynamic> j)
      : id = j['id'],
        title = j['title'],
        summary = j['summary'],
        icon = j['icon'],
        module = j['module'] ?? 'Course',
        lessons = (j['lessons'] as List).map((e) => Lesson(e)).toList(),
        questions = (j['questions'] as List).map((e) => Question(e)).toList();
  String get pdf => 'assets/pdfs/$id.pdf';
}

Future<List<Course>> loadCourses() async {
  final raw = await rootBundle.loadString('assets/courses.json');
  return (jsonDecode(raw) as List).map((e) => Course(e)).toList();
}
