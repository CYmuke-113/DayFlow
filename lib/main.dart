
import 'package:dayflow/event_reminder_sync.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import 'todo.dart';
import 'schedule_event.dart';
import 'settings_page.dart';
import 'notification_service.dart';
import 'reminder.dart';
import 'todo_dialog.dart';
import 'todo_reminder_sync.dart';
import 'event_dialog.dart';
import 'event_reminder_sync.dart';
import 'date_time_format.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final notificationService = NotificationService();
  await notificationService.init();
  runApp(DayFlowApp(notificationService: notificationService));
}

class DayFlowApp extends StatelessWidget {
  final NotificationService notificationService;

  const DayFlowApp({super.key, required this.notificationService});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DayFlow',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.teal,
      ),
      home: HomePage(notificationService: notificationService),
    );
  }
}

class HomePage extends StatefulWidget {
  final NotificationService notificationService;

  const HomePage({super.key, required this.notificationService});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selectedTab = 0;
  final prefs = SharedPreferencesAsync();
  bool isLoadingEvents = true, isLoadingTodos = true;
  late final TodoReminderSync todoReminderSync;
  late final EventReminderSync eventReminderSync;

  final List<ScheduleEvent> events = [
    ScheduleEvent(
        title: '学习 Flutter',
        startTime: DateTime(2026, 10, 9, 14, 30)
    ),
  ];

  final List<Todo> todos = [
    Todo(title: '完成 Flutter Demo'),
    Todo(title: '阅读微北洋项目代码'),
  ];

  @override
  void initState() {
    super.initState();
    todoReminderSync = TodoReminderSync(widget.notificationService);
    eventReminderSync = EventReminderSync(widget.notificationService);
    loadTodos();
    loadEvents();
  }

  Future<void> addEvent() async {
    // 显示新增日程弹窗
    final result = await showEventDialog(context: context);

    if (!mounted || result == null || result.title.isEmpty) {
      return;
    }

    final title = result.title;
    final startTime = result.startTime;
    final endTime = result.endTime;
    final reminderOffsets = result.reminderOffsets;

    // 用offsets列表生成reminders列表
    List<Reminder> reminders = [];
    if (reminderOffsets.isNotEmpty) {
      reminders = await generateRemindersFromOffsets(reminderOffsets);

      if (!mounted) return;
    }

    // 构造新的日程对象
    final newEvent = ScheduleEvent(
      title: title,
      startTime: startTime,
      endTime: endTime,
      reminders: reminders,
    );

    // 添加新日程并更新界面状态
    setState(() {
      // 添加新日程
      events.add(newEvent);

      // 将日程按开始时间排序
      events.sort((a, b) {
        return a.startTime.compareTo(b.startTime);
      });
    });

    // 保存日程数据
    await saveEvents();

    // 同步日程提醒
    await eventReminderSync.syncEventReminder(null, newEvent);
  }

  Future<void> editEvent(ScheduleEvent event) async {
    // 获得旧待办Reminders的Offset列表
    List<Duration> initialReminderOffsets = [];
    for(final reminder in event.reminders ?? []) {
      initialReminderOffsets.add(reminder.offset);
    }

    // 显示编辑日程弹窗
    final result = await showEventDialog(
        context: context,
        title: event.title,
        startTime: event.startTime,
        endTime: event.endTime,
        initialReminderOffsets: initialReminderOffsets,
        isEditing: true,
    );

    if (!mounted ||  result == null || result.title.isEmpty) {
      return;
    }

    final title = result.title;
    final startTime = result.startTime;
    final endTime = result.endTime;
    final reminderOffsets = result.reminderOffsets;
    final index = events.indexOf(event);

    if(index == -1) {
      return;
    }

    // 用offsets列表生成reminders列表
    List<Reminder> reminders = [];
    if (reminderOffsets.isNotEmpty) {
      reminders = await generateRemindersFromOffsets(reminderOffsets);

      if (!mounted) return;
    }

    // 构造新的日程对象
    final newEvent = ScheduleEvent(
        title: title,
        startTime: startTime,
        endTime: endTime,
        reminders: reminders,
    );

    // 更新日程列表并更新界面状态
    setState(() {
      // 更新日程
      events[index] = newEvent;

      // 将日程按开始时间排序
      events.sort((a, b) {
        return a.startTime.compareTo(b.startTime);
      });
    });

    // 保存日程数据
    await saveEvents();

    // 同步日程提醒
    await eventReminderSync.syncEventReminder(event, newEvent);
  }

  Future<void> saveEvents() async {
    final data = <Map<String, dynamic>>[];
    for(final event in events) {
      data.add(event.toJson());
    }

    final jsonText = jsonEncode(data);

    await prefs.setString('events', jsonText);

    debugPrint("日程保存调用已完成");
  }

  Future<void> loadEvents() async {
    final jsonText = await prefs.getString('events');

    if(!mounted) {
      return;
    }

    if(jsonText == null) {
      setState( () {
        isLoadingEvents = false;
      });
      return;
    }

    final data = jsonDecode(jsonText) as List<dynamic>;

    final restoredEvents = <ScheduleEvent>[];
    for (final item in data) {
      restoredEvents.add(ScheduleEvent.fromJson(item as Map<String, dynamic>));
    }

    setState(() {
      events.clear();
      events.addAll(restoredEvents);
      isLoadingEvents = false;
    });
  }

  Future<void> addTodo() async {
    //显示新增待办弹窗
    final result = await showTodoDialog(context: context);

    if (!mounted || result == null || result.title.isEmpty) {
      return;
    }

    final title = result.title;
    final deadline = result.deadline;
    final reminderOffsets = result.reminderOffsets;

    // 用offsets列表生成reminders列表
    List<Reminder> reminders = [];
    if (reminderOffsets.isNotEmpty && deadline != null) {
      reminders = await generateRemindersFromOffsets(reminderOffsets);

      if (!mounted) return;
    }

    // 构造新的待办对象
    final newTodo = Todo(
      title: title,
      deadline: deadline,
      reminders: reminders,
    );

    // 添加新待办并更新界面状态
    setState(() {
      todos.add(newTodo);
    });

    // 保存待办数据
    await saveTodos();

    // 同步待办提醒
    await todoReminderSync.syncTodoReminder(null, newTodo);
  }

  Future<void> editTodo(Todo todo) async {
    // 获得旧待办Reminders的Offset列表
    List<Duration> initialReminderOffsets = [];
    for(final reminder in todo.reminders ?? []) {
      initialReminderOffsets.add(reminder.offset);
    }

    // 显示编辑待办弹窗
    final result = await showTodoDialog(
        context: context,
        title: todo.title,
        deadline: todo.deadline,
        initialReminderOffsets: initialReminderOffsets,
        isEditing: true,
    );

    if (!mounted || result == null || result.title.isEmpty) {
      return;
    }

    final title = result.title;
    final deadline = result.deadline;
    final reminderOffsets = result.reminderOffsets;
    final index = todos.indexOf(todo);

    if(index == -1) {
      return;
    }

    // 用offsets列表生成reminders列表
    List<Reminder> reminders = [];
    if (reminderOffsets.isNotEmpty && deadline != null) {
      reminders = await generateRemindersFromOffsets(reminderOffsets);

      if (!mounted) return;
    }

    // 构造新的待办对象
    final newTodo = Todo(
      title: title,
      deadline: deadline,
      isDone: todo.isDone,
      reminders: reminders,
    );

    // 更新待办列表并更新页面状态
    setState(() {
      todos[index] = newTodo;
    });

    // 保存待办数据
    await saveTodos();

    // 同步待办提醒
    await todoReminderSync.syncTodoReminder(todo, newTodo);
  }

  Future<void> saveTodos() async {
    final data = <Map<String, dynamic>>[];
    for (final todo in todos) {
      data.add(todo.toJson());
    }

    final jsonText = jsonEncode(data);

    debugPrint(data.toString());
    debugPrint(jsonText);

    await prefs.setString('todos', jsonText);

    debugPrint('待办保存调用已完成');
  }

  Future<void> loadTodos() async {
    final jsonText = await prefs.getString('todos');

    if (!mounted) {
      return;
    }

    if (jsonText == null) {
      setState(() {
        isLoadingTodos = false;
      });
      return;
    }

    final data = jsonDecode(jsonText) as List<dynamic>;

    final restoredTodos = <Todo>[];
    for (final item in data) {
      restoredTodos.add(Todo.fromJson(item as Map<String, dynamic>));
    }

    setState(() {
      todos.clear();
      todos.addAll(restoredTodos);
      isLoadingTodos = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isSchedule = selectedTab == 0;
    final isLoading = isSchedule ? isLoadingEvents : isLoadingTodos;

    return Scaffold(
      appBar: AppBar(
        title: Text(isSchedule ? '日程' : '待办'),
        actions: [
          IconButton(
            icon: const Icon(Icons.menu),
            tooltip: '设置',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                    builder: (context) {
                      return SettingsPage(
                          notificationService: widget.notificationService
                      );
                    }
                )
              );
            },
          )
        ],
      ),

      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: isSchedule ? events.length : todos.length,
        itemBuilder: (context, index) {
          final title = isSchedule ? events[index].title : todos[index].title;
          return Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              horizontalTitleGap: 4,
              leading: isSchedule
                ? const Icon(Icons.circle, size: 8)
                : Checkbox(
                  value: todos[index].isDone,
                  onChanged: (value) async {
                    if (value == null) {
                      return;
                    }
                    final todo = todos[index];
                    setState(() {
                      todo.isDone = value;
                    });
                    await saveTodos();
                    await todoReminderSync.syncTodoReminder(todo, todo);
                  },
                ),
              onTap: () async {
                if(isSchedule) {
                  await editEvent(events[index]);
                } else {
                  await editTodo(todos[index]);
                }
              },
              onLongPress: () async {
                final action = await showModalBottomSheet<String>(
                    context: context,
                    builder: (sheetContext) {
                      return SafeArea(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(height: 20),
                              ListTile(
                                title: const Text(
                                    '删除',
                                    style: TextStyle(color: Colors.red),
                                ),
                                onTap: () {
                                  Navigator.pop(sheetContext, 'delete');
                                },
                              ),
                              ListTile(
                                title: const Text(
                                    '取消',
                                    style: TextStyle(color: Colors.black),
                                ),
                                onTap: () {
                                  Navigator.pop(sheetContext);
                                },
                              )
                            ],
                          )
                      );
                    }
                );

                if(!context.mounted || action == null) {
                  return;
                }

                if(action == 'delete') {
                  final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) {
                        final String type = isSchedule ? '日程' : '待办';
                        return AlertDialog(
                          title: Text('确认删除'),
                          content: Text('确定要删除$type $title 吗？'),
                          actions: [
                            TextButton(
                                onPressed: () {
                                  Navigator.pop(dialogContext, false);
                                },
                                child: Text('取消')
                            ),
                            FilledButton(
                                onPressed: () {
                                  Navigator.pop(dialogContext, true);
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.white,
                                ),
                                child: Text('删除')
                            ),
                          ],
                        );
                      }
                  );

                  if(!context.mounted || confirmed != true) {
                    return;
                  }

                  // 删除待办或日程
                  if(isSchedule) {
                    final eventToDelete = events[index];
                    await eventReminderSync.syncEventReminder(eventToDelete, null);
                    setState(() {
                      events.remove(eventToDelete);
                    });
                    await saveEvents();
                  } else {
                    final todoToDelete = todos[index];
                    await todoReminderSync.syncTodoReminder(todoToDelete, null);
                    setState(() {
                      todos.remove(todoToDelete);
                    });
                    await saveTodos();
                  }
                }
              },
              title: Text(title),
              subtitle: isSchedule
                  ? Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              '开始：${formatDateTime(events[index].startTime)}',
                          ),
                          if(events[index].endTime != null)
                            Text(
                              '结束：${formatDateTime(events[index].endTime!)}',
                            )
                        ],
                  )
                  : todos[index].deadline == null
                    ? null
                    : Text('截止：${formatDateTime(todos[index].deadline!)}'),
            ),
          );
        },
      ),

      floatingActionButton: isLoading
          ? null
          : FloatingActionButton(
        onPressed: isSchedule ? addEvent : addTodo,
        child: const Icon(Icons.add),
      ),

      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedTab,
        onDestinationSelected: (index) {
          setState(() {
            selectedTab = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.calendar_month),
            label: '日程',
          ),
          NavigationDestination(
            icon: Icon(Icons.checklist),
            label: '待办',
          ),
        ],
      ),
    );
  }

  Future<List<Reminder>> generateRemindersFromOffsets(
      List<Duration> offsets
  ) async {
    // 读取存储的id值并分配id
    final firstId = await prefs.getInt('nextReminderId') ?? 2;
    await prefs.setInt('nextReminderId', firstId + offsets.length);

    //生成将要返回的reminders列表
    List<Reminder> reminders = [];
    for (var i = 0; i < offsets.length; i++) {
      reminders.add(
        Reminder(
          id: firstId + i,
          offset: offsets[i],
        ),
      );
    }
    return reminders;
  }
}