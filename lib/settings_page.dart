import 'package:flutter/material.dart';
import 'notification_service.dart';

class SettingsPage extends StatelessWidget {
  final NotificationService notificationService;

  const SettingsPage({super.key, required this.notificationService});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('设置')
      ),
      body: ElevatedButton(
          onPressed: notificationService.sendTestNotification,
          child: Text('发送测试通知')
      ),
      bottomNavigationBar: const SafeArea(
          child: Padding(
            padding: EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'DayFlow  |  1.5.0',
                  style: TextStyle(color: Colors.grey),
                ),
                SizedBox(height: 4),
                Text(
                  'By CYmuke',
                  style: TextStyle(
                      color: Colors.grey,
                      fontStyle: FontStyle.italic,
                  ),
                )
              ],
            ),
          )
      ),
    );
  }
}