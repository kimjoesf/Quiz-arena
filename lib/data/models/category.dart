// A trivia category from Open Trivia DB, e.g. id "17", name "Science & Nature".
class Category {
  const Category({required this.id, required this.name});

  final String id;
  final String name;

  /// From the API: {"id": 17, "name": "Science & Nature"}
  factory Category.fromOtdb(Map<String, dynamic> json) =>
      Category(id: '${json['id']}', name: json['name'] as String);

  /// A row of the SQLite `categories` table.
  factory Category.fromMap(Map<String, Object?> row) =>
      Category(id: row['id'] as String, name: row['name'] as String);

  Map<String, Object?> toMap() => {'id': id, 'name': name};
}
