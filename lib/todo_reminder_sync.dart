import 'notification_service.dart';
import 'todo.dart';
import 'reminder_sync.dart';

class TodoReminderSync {
  final ReminderSync _reminderSync;

  TodoReminderSync(NotificationService notificationService)
    : _reminderSync = ReminderSync(notificationService);

  Future<void> syncTodoReminder(Todo? oldTodo, Todo? newTodo) async {
    await _reminderSync.syncReminder(
        reminderType: ReminderType.todoReminder,
        oldReminders: oldTodo?.reminders,
        newReminders: newTodo == null || newTodo.isDone
            ? null
            : newTodo.reminders,
        baseTime: newTodo?.deadline,
        title: newTodo?.title,
    );
  }
}