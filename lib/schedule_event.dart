import 'reminder.dart';

class ScheduleEvent {
  final String title;
  final DateTime startTime;
  final DateTime? endTime;
  List<Reminder>? reminders;

  ScheduleEvent({
    required this.title,
    required this.startTime,
    this.endTime,
    this.reminders
  });

  Map<String, dynamic> toJson() {
    List<Map<String, dynamic>> reminderJsons = [];
    if(reminders != null) {
      for(final reminder in reminders!) {
        reminderJsons.add(reminder.toJson());
      }
    }

    return {
      'title': title,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime?.toIso8601String(),
      'reminders': reminderJsons,
    };
  }

  factory ScheduleEvent.fromJson(Map<String, dynamic> json) {
    final endTimeText = json['endTime'] as String?;
    final remindersTextList = json['reminders'] as List<dynamic>?;

    List<Reminder> parsedReminders = [];
    if(remindersTextList != null) {
      for(final reminderText in remindersTextList) {
        parsedReminders.add(
            Reminder.fromJson(reminderText as Map<String, dynamic>)
        );
      }
    }

    return ScheduleEvent(
        title: json['title'] as String,
        startTime: DateTime.parse(json['startTime'] as String),
        endTime: endTimeText == null
          ? null
          : DateTime.parse(endTimeText),
        reminders: parsedReminders,
    );
  }
}