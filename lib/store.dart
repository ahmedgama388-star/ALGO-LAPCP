import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

const passMark = 70; // % needed to unlock the next step
const examSize = 8; // questions drawn from the bank for each exam

class Progress extends ChangeNotifier {
  final SharedPreferences _p;
  Progress(this._p);

  static Future<Progress> load() async => Progress(await SharedPreferences.getInstance());

  String get lang {
    final l = forcedLang.isNotEmpty ? forcedLang : (_p.getString('lang') ?? 'en');
    uiLang = l;
    return l;
  }
  Future<void> setLang(String l) async {
    await _p.setString('lang', l);
    notifyListeners();
  }

  int get xp => _p.getInt('xp') ?? 0;
  int get streak => _p.getInt('streak') ?? 0;
  int best(String id) => _p.getInt('best_$id') ?? 0;
  bool passed(String id) => best(id) >= passMark;

  /// Step [i] is open when it is the first one or the previous one is passed.
  bool unlocked(List<String> ids, int i) => i == 0 || passed(ids[i - 1]);

  double overall(List<String> ids) =>
      ids.isEmpty ? 0 : ids.where(passed).length / ids.length;

  Future<int> finishExam(String id, int correct, int total) async {
    final pct = (correct * 100 / total).round();
    final firstPass = pct >= passMark && !passed(id);
    final gained = correct * 10 + (firstPass ? 50 : 0);
    if (pct > best(id)) await _p.setInt('best_$id', pct);
    await _p.setInt('xp', xp + gained);
    await _touchStreak();
    notifyListeners();
    return gained;
  }

  Future<void> _touchStreak() async {
    final today = DateTime.now();
    final key = '${today.year}-${today.month}-${today.day}';
    final last = _p.getString('last_day');
    if (last == key) return;
    final y = today.subtract(const Duration(days: 1));
    final yKey = '${y.year}-${y.month}-${y.day}';
    await _p.setInt('streak', last == yKey ? streak + 1 : 1);
    await _p.setString('last_day', key);
  }

  Future<void> reset() async {
    await _p.clear();
    notifyListeners();
  }
}
