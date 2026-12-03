import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart';

class NotificationService {
  final _notifications = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    await _notifications.initialize(settings: InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher')
    ));
  }

  Future<bool> requestPermission() async {
    final android = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission();
    return granted == true ? true : false;
  }

  Future<bool> requestExactAlarmPermission() async {
    final android = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestExactAlarmsPermission();
    return granted == true ? true : false;
  }

  Future<void> sendTestNotification() async {
    final permissionGranted = await requestPermission();
    if(!permissionGranted) return;
    const notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails('test', '测试通知')
    );
    await _notifications.show(
      id: 1,
      title: 'DayFlow',
      body: '这是一条测试通知喵。',
      notificationDetails: notificationDetails
    );
  }

  Future<void> scheduleNotification({
    required int id,
    required DateTime scheduleTime,
    String title = 'DayFlow',
    String body = '你设置的提醒时间到啦',
  }) async {
    final permissionGranted = await requestExactAlarmPermission()
        & await requestPermission();
    if(!permissionGranted) return;
    final zonedScheduleTime = TZDateTime.from(scheduleTime, UTC);
    const notificationDetails = NotificationDetails(
        android: AndroidNotificationDetails('reminders', '日程与待办提醒')
    );
    await _notifications.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: zonedScheduleTime,
        notificationDetails: notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle
    );
  }

  Future<void> cancelNotification(int id) async {
    await _notifications.cancel(id: id);
  }
}