import '../../core/models/models.dart';

/// Pure maths for the focus statistics screen: no widgets, no database, so it
/// can be tested against real numbers instead of screenshots.
class FocusStats {
  FocusStats({required this.sessions, required this.activities});

  /// Sessions inside the chosen range, oldest first.
  final List<FocusSession> sessions;
  final List<Activity> activities;

  bool get isEmpty => sessions.isEmpty;
  int get count => sessions.length;
  int get totalMinutes => sessions.fold<int>(0, (sum, s) => sum + s.minutes);
  double get totalHours => totalMinutes / 60;

  /// Longest single session in the range, or null.
  FocusSession? get best {
    if (sessions.isEmpty) return null;
    return sessions.reduce((a, b) => b.minutes > a.minutes ? b : a);
  }

  /// Minutes per activity id, biggest first.
  List<MapEntry<int, int>> get byActivity {
    final map = <int, int>{};
    for (final s in sessions) {
      map[s.activityId] = (map[s.activityId] ?? 0) + s.minutes;
    }
    final list = map.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return list;
  }

  String activityName(int id, bool arabic) {
    for (final a in activities) {
      if (a.id == id) return a.title;
    }
    return arabic ? 'مهمة محذوفة' : 'Deleted task';
  }

  /// 24 buckets, minutes focused in each hour of the day.
  List<int> get byHour {
    final hours = List<int>.filled(24, 0);
    for (final s in sessions) {
      final t = DateTime.tryParse(s.startedAt);
      if (t == null) continue;
      hours[t.hour] += s.minutes;
    }
    return hours;
  }

  /// Minutes per day, keyed by the session's date.
  Map<String, int> get byDay {
    final map = <String, int>{};
    for (final s in sessions) {
      map[s.date] = (map[s.date] ?? 0) + s.minutes;
    }
    return map;
  }

  /// Minutes per calendar month for the last [months] months, oldest first,
  /// including months with nothing in them.
  static List<int> monthlyTrend(List<FocusSession> all, DateTime now, {int months = 6}) {
    final out = <int>[];
    for (var i = months - 1; i >= 0; i--) {
      final m = DateTime(now.year, now.month - i, 1);
      final next = DateTime(m.year, m.month + 1, 1);
      final total = all
          .where((s) {
            final d = DateTime.tryParse(s.date);
            if (d == null) return false;
            return !d.isBefore(m) && d.isBefore(next);
          })
          .fold<int>(0, (sum, s) => sum + s.minutes);
      out.add(total);
    }
    return out;
  }

  /// Month labels for [monthlyTrend], oldest first.
  static List<String> monthLabels(DateTime now, {int months = 6, required bool arabic}) {
    const en = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const ar = ['ينا', 'فبر', 'مار', 'أبر', 'ماي', 'يون', 'يول', 'أغس', 'سبت', 'أكت', 'نوف', 'ديس'];
    final out = <String>[];
    for (var i = months - 1; i >= 0; i--) {
      final m = DateTime(now.year, now.month - i, 1);
      out.add((arabic ? ar : en)[m.month - 1]);
    }
    return out;
  }

  /// Sessions whose date falls inside [start]..[end] (both inclusive, by day).
  static List<FocusSession> within(List<FocusSession> all, DateTime start, DateTime end) {
    final from = DateTime(start.year, start.month, start.day);
    final to = DateTime(end.year, end.month, end.day).add(const Duration(days: 1));
    return all.where((s) {
      final d = DateTime.tryParse(s.date);
      if (d == null) return false;
      return !d.isBefore(from) && d.isBefore(to);
    }).toList();
  }

  /// Minutes focused on one calendar day.
  static int minutesOn(List<FocusSession> all, DateTime day) {
    final key = dateKey(day);
    return all.where((s) => s.date == key).fold<int>(0, (sum, s) => sum + s.minutes);
  }
}
