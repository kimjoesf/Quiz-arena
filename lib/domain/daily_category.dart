import '../data/models/category.dart';

/// Picks the daily challenge's category from the date, so every player gets
/// the same one on the same day. The list is fixed (not the cached API list),
/// so the choice never depends on what a phone has downloaded, and it works
/// offline. Only Open Trivia DB categories with plenty of medium questions.
class DailyCategory {
  DailyCategory._();

  static const rotation = [
    Category(id: '9', name: 'General Knowledge'),
    Category(id: '10', name: 'Entertainment: Books'),
    Category(id: '11', name: 'Entertainment: Film'),
    Category(id: '12', name: 'Entertainment: Music'),
    Category(id: '14', name: 'Entertainment: Television'),
    Category(id: '15', name: 'Entertainment: Video Games'),
    Category(id: '17', name: 'Science & Nature'),
    Category(id: '18', name: 'Science: Computers'),
    Category(id: '21', name: 'Sports'),
    Category(id: '22', name: 'Geography'),
    Category(id: '23', name: 'History'),
    Category(id: '27', name: 'Animals'),
  ];

  /// The category for [date]'s calendar day. The next day gives the next one.
  static Category forDate(DateTime date) {
    final day =
        DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
    return rotation[day % rotation.length];
  }
}
