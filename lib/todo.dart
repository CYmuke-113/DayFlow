import 'reminder.dart';

class Todo {
  final String title;
  bool isDone;
  final DateTime? deadline;
  List<Reminder>? reminders;

  Todo({
    required this.title,
    this.isDone = false,
    this.deadline,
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
      'isDone': isDone,
      'dueDate': deadline?.toIso8601String(),
      'reminders': reminderJsons,
    };
  }

  factory Todo.fromJson(Map<String, dynamic> json) {
    final deadlineText = json['dueDate'] as String?;
    final remindersTextList = json['reminders'] as List<dynamic>?;

    List<Reminder> parsedReminders = [];
    if(remindersTextList != null) {
      for(final reminderText in remindersTextList) {
        parsedReminders.add(
            Reminder.fromJson(reminderText as Map<String, dynamic>)
        );
      }
    }

    return Todo(
      title: json['title'] as String,
      isDone: json['isDone'] as bool,
      deadline: deadlineText == null
          ? null
          : DateTime.parse(deadlineText),
      reminders: parsedReminders,
    );
  }
}