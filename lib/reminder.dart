class Reminder {
  final int id;
  final Duration offset;

  Reminder({
    required this.id,
    required this.offset
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'offsetMinutes': offset.inMinutes,
    };
  }

  factory Reminder.fromJson(Map<String, dynamic> json) {
    return Reminder(
        id: json['id'] as int,
        offset: Duration(minutes: json['offsetMinutes'] as int)
    );
  }
}