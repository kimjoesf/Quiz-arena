// Progression helpers. Member 4 adds the XP, level and streak rules here.
class Progression {
  Progression._();

  /// The id of the weekly leaderboard a date belongs to, e.g. "2026-W51".
  /// Weeks start on Monday (ISO 8601 week numbers).
  static String weekId(DateTime date) {
    final day = DateTime.utc(date.year, date.month, date.day);
    final thursday = day.add(Duration(days: 4 - day.weekday));
    final firstDay = DateTime.utc(thursday.year, 1, 1);
    final week = thursday.difference(firstDay).inDays ~/ 7 + 1;
    return '${thursday.year}-W${week.toString().padLeft(2, '0')}';
  }
}
