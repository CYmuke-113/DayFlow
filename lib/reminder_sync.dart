import 'notification_service.dart';
import 'reminder.dart';

enum ReminderType {
  todoReminder,
  eventReminder
}

class ReminderSync {
  final NotificationService _notificationService;

  ReminderSync(this._notificationService);

  Future<void> syncReminder({
    required ReminderType reminderType,
    List<Reminder>? oldReminders,
    List<Reminder>? newReminders,
    DateTime? baseTime,
    String? title,
  }) async {
    //取消旧通知
    if(oldReminders != null) {
      for(final reminder in oldReminders) {
        await _notificationService.cancelNotification(reminder.id);
      }
    }

    //安排新通知
    if(newReminders != null && baseTime != null && title != null) {
      final now = DateTime.now();

      //根据提醒类型确定通知标题
      final notificationTitle = switch (reminderType) {
        ReminderType.todoReminder => '待办提醒',
        ReminderType.eventReminder => '日程提醒',
      };

      for(final reminder in newReminders) {
        //判断这条通知是否在未来
        final offset = reminder.offset;
        final at = baseTime.subtract(offset);
        if(!at.isAfter(now)) {
          continue;
        }

        //拼接通知的body
        String body = '「$title」还有';
        if (offset.inMinutes == 0) {
          body += '不到 1 分钟';
        } else {
          final days = offset.inDays;
          final hours = offset.inHours % 24;
          final minutes = offset.inMinutes % 60;
          if(days != 0) {
            body += '$days天';
          }
          if(hours != 0) {
            body += '$hours小时';
          }
          if(minutes != 0) {
            body += '$minutes分钟';
          }
        }
        body += switch (reminderType) {
          ReminderType.todoReminder => '截止',
          ReminderType.eventReminder => '开始',
        };

        //安排通知
        await _notificationService.scheduleNotification(
          id: reminder.id,
          scheduleTime: at,
          title: notificationTitle,
          body: body,
        );
      }
    }
  }
}