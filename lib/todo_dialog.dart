import 'package:flutter/material.dart';

String formatDateTime(DateTime time) {
  final month = time.month.toString().padLeft(2, '0');
  final day = time.day.toString().padLeft(2, '0');
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');

  return '${time.year}-$month-$day $hour:$minute';
}

class TodoFormResult {
  final String title;
  final DateTime? deadline;
  final List<Duration> reminderOffsets;

  TodoFormResult({
    required this.title,
    this.deadline,
    this.reminderOffsets = const []
  });
}

Future<TodoFormResult?> showTodoDialog({
    required BuildContext context,
    String title = '',
    DateTime? deadline,
    List<Duration> initialReminderOffsets = const [],
    bool isEditing = false,
}) async {
  final List<Duration> draftReminderOffsets = [];
  final Map<Duration, String> presetReminderOffsets = {
    const Duration(minutes: 15): '15 分钟',
    const Duration(hours: 2): '2 小时',
    const Duration(days: 1): '1 天',
  };
  bool invalidReminder = false;

  void validateReminder() {
    invalidReminder = false;
    final now = DateTime.now();

    if (deadline != null) {
      for (final offset in draftReminderOffsets) {
        final at = deadline!.subtract(offset);
        if (!at.isAfter(now)) {
          invalidReminder = true;
          break;
        }
      }
    }
  }

  // 从初始提前量中筛选出还没过期的放进草稿
  if(deadline != null) {
    final oldDeadline = deadline;
    final now = DateTime.now();
    for (final offset in initialReminderOffsets) {
      final at = oldDeadline.subtract(offset);
      if (!draftReminderOffsets.contains(offset) && at.isAfter(now)) {
        draftReminderOffsets.add(offset);
      }
      // 兼容之前设置过的、没有出现在预设中的提前量
      presetReminderOffsets.putIfAbsent(
        offset, () => '${offset.inMinutes} 分钟',
      );
    }
  }

  validateReminder();

  return showDialog<TodoFormResult>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isEditing ? '编辑待办' : '新增待办'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      initialValue: title,
                      autofocus: true,
                      decoration: const InputDecoration(
                          hintText: '输入待办内容'
                      ),
                      onChanged: (value) {
                        setDialogState(() {
                          title = value;
                        });
                      },
                    ),
                    const SizedBox(height: 20),
                    const Text('截止时间'),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton.icon(
                            icon: const Icon(Icons.calendar_month),
                            label: Text(
                                deadline == null
                                    ? '未设置'
                                    : formatDateTime(deadline!)
                            ),
                            onPressed: () async {
                              final now = DateTime.now();

                              final date = await showDatePicker(
                                  context: context,
                                  initialDate: deadline == null
                                      || deadline!.isBefore(now)
                                      ? now
                                      :deadline,
                                  firstDate: now,
                                  lastDate: DateTime(
                                      now.year + 5,
                                      12,
                                      31
                                  )
                              );

                              if (!context.mounted || date == null) {
                                return;
                              }

                              final time = await showTimePicker(
                                  context: context,
                                  initialTime: deadline == null
                                      ? TimeOfDay.fromDateTime(now)
                                      : TimeOfDay.fromDateTime(deadline!)
                              );

                              if (!context.mounted || time == null) {
                                return;
                              }

                              setDialogState(() {
                                deadline = DateTime(
                                    date.year,
                                    date.month,
                                    date.day,
                                    time.hour,
                                    time.minute
                                );
                                validateReminder();
                              });
                            },
                          ),
                        ),
                        if (deadline != null)
                          IconButton(
                            icon: const Icon(Icons.close),
                            tooltip: '清除截止时间',
                            onPressed: () {
                              setDialogState(() {
                                deadline = null;
                                draftReminderOffsets.clear();
                                invalidReminder = false;
                              });
                            },
                          )
                      ],
                    ),
                    const Text('提前提醒'),
                    Wrap(
                      spacing: 8.0,
                      children: [
                        for(final option in presetReminderOffsets.entries)
                          FilterChip(
                            label: Text(option.value),
                            selected: draftReminderOffsets.contains(
                                option.key
                            ),
                            onSelected: deadline == null ? null : (selected) {
                              setDialogState(() {
                                if(selected) {
                                  draftReminderOffsets.add(option.key);
                                } else {
                                  draftReminderOffsets.remove(option.key);
                                }

                                validateReminder();
                              });
                            },
                          )
                      ],
                    ),
                    if (invalidReminder) Text(
                      '提醒时间必须晚于现在',
                      style: TextStyle(color: Colors.red),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('取消'),
                ),
                FilledButton(
                  onPressed: title.trim() == '' || invalidReminder
                      ? null
                      : () {
                    setDialogState(() {
                      validateReminder();
                    });
                    if(invalidReminder) {
                      return;
                    }
                    Navigator.pop(
                        dialogContext,
                        TodoFormResult(
                            title: title.trim(),
                            deadline: deadline,
                            reminderOffsets: draftReminderOffsets,
                        )
                    );
                  },
                  child: Text(isEditing ? '保存' : '添加'),
                ),
              ],
            );
          }
      );
    },
  );
}