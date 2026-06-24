class LocalReminder {
  final String id;
  final String title;
  final DateTime reminderTime;

  const LocalReminder({
    required this.id,
    required this.title,
    required this.reminderTime,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'reminderTime': reminderTime.toIso8601String(),
      };

  factory LocalReminder.fromJson(Map<String, dynamic> json) {
    return LocalReminder(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      reminderTime: DateTime.tryParse(json['reminderTime'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
