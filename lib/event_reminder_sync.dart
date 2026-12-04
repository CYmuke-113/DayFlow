import 'notification_service.dart';
import 'schedule_event.dart';
import 'reminder_sync.dart';

class EventReminderSync {
  final ReminderSync _reminderSync;

  EventReminderSync(NotificationService notificationService)
      : _reminderSync = ReminderSync(notificationService);

  Future<void> syncEventReminder(
      ScheduleEvent? oldEvent,
      ScheduleEvent? newEvent
  ) async {
    await _reminderSync.syncReminder(
      reminderType: ReminderType.eventReminder,
      oldReminders: oldEvent?.reminders,
      newReminders: newEvent?.reminders,
      baseTime: newEvent?.startTime,
      title: newEvent?.title,
    );
  }
}