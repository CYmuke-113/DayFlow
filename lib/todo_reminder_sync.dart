import 'notification_service.dart';
import 'todo.dart';
import 'reminder.dart';

class TodoReminderSync {
  final NotificationService _notificationService;

  TodoReminderSync(this._notificationService);

  Future<void> syncTodoReminder(Todo? oldTodo, Todo? newTodo) async {
    //取消旧待办的通知
    if(oldTodo != null) {
      for(final reminder in oldTodo.reminders ?? <Reminder>[]) {
        await _notificationService.cancelNotification(reminder.id);
      }
    }

    //安排新待办的通知
    if(newTodo != null && !newTodo.isDone) {
      final now = DateTime.now();
      final deadline = newTodo.deadline;
      if(deadline != null) {
        for(final reminder in newTodo.reminders ?? <Reminder>[]) {
          //判断这条通知是否在未来
          final offset = reminder.offset;
          final at = deadline.subtract(offset);
          if(!at.isAfter(now)) {
            continue;
          }

          //拼接通知的body
          String body = '「${newTodo.title}」还有';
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
          body += '截止';

          //安排通知
          await _notificationService.scheduleNotification(
            id: reminder.id,
            scheduleTime: at,
            title: '待办提醒',
            body: body,
          );
        }
      }
    }
  }
}