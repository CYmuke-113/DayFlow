import 'package:flutter/material.dart';
import 'date_time_format.dart';

class EventFormResult {
  final String title;
  final DateTime startTime;
  final DateTime? endTime;
  final List<Duration> reminderOffsets;

  EventFormResult({
      required this.title,
      required this.startTime,
      this.endTime,
      this.reminderOffsets = const []
  });
}

Future<EventFormResult?> showEventDialog({
    required BuildContext context,
    String title = '',
    DateTime? startTime,
    DateTime? endTime,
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

    if (startTime != null) {
      for (final offset in draftReminderOffsets) {
        final at = startTime!.subtract(offset);
        if (!at.isAfter(now)) {
          invalidReminder = true;
          break;
        }
      }
    }
  }

  // 从初始提前量中筛选出还没过期的放进草稿
  if(startTime != null) {
    final oldStartTime = startTime;
    final now = DateTime.now();
    for (final offset in initialReminderOffsets) {
      final at = oldStartTime.subtract(offset);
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

  return showDialog<EventFormResult> (
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final invalidTimeRange = startTime != null
                && endTime != null
                && endTime!.isBefore(startTime!);
            return AlertDialog(
              title: Text(isEditing ? '编辑日程' : '新增日程'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      initialValue: title,
                      autofocus: true,
                      decoration: const InputDecoration(
                          hintText: '输入日程内容'
                      ),
                      onChanged: (value) {
                        setDialogState(() {
                          title = value;
                        });
                      },
                    ),
                    const SizedBox(height: 20),
                    const Text('开始时间'),
                    Row(
                      children: [
                        Expanded(
                            child: TextButton.icon(
                              icon: const Icon(Icons.calendar_month),
                              label: Text(
                                  startTime == null
                                      ? '未设置'
                                      : formatDateTime(startTime!)
                              ),
                              onPressed: () async {
                                final now = DateTime.now();

                                final date = await showDatePicker(
                                    context: context,
                                    initialDate: startTime == null
                                        || startTime!.isBefore(now)
                                        ? now
                                        : startTime,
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
                                    initialTime: startTime == null
                                        ? TimeOfDay.fromDateTime(now)
                                        : TimeOfDay.fromDateTime(startTime!)
                                );

                                if (!context.mounted || time == null) {
                                  return;
                                }

                                setDialogState(() {
                                  startTime = DateTime(
                                      date.year,
                                      date.month,
                                      date.day,
                                      time.hour,
                                      time.minute
                                  );
                                  validateReminder();
                                });
                              },
                            )
                        ),
                      ],
                    ),
                    if (startTime == null)
                      Text(
                        '开始时间为必填项！',
                        style: TextStyle(
                            color: Colors.red
                        ),
                      ),
                    const SizedBox(height: 20),
                    const Text('结束时间'),
                    Row(
                        children: [
                          Expanded(
                              child: TextButton.icon(
                                icon: const Icon(Icons.calendar_month),
                                label: Text(
                                    endTime == null
                                        ? '未设置'
                                        : formatDateTime(endTime!)
                                ),
                                onPressed: () async {
                                  final now = DateTime.now();

                                  final date = await showDatePicker(
                                      context: context,
                                      initialDate: endTime == null
                                          || endTime!.isBefore(now)
                                          ? now
                                          : endTime,
                                      firstDate: now,
                                      lastDate: DateTime(
                                          now.year + 5,
                                          12,
                                          31
                                      )
                                  );

                                  if(!context.mounted || date == null) {
                                    return;
                                  }

                                  final time = await showTimePicker(
                                      context: context,
                                      initialTime: endTime == null
                                          ? TimeOfDay.fromDateTime(now)
                                          : TimeOfDay.fromDateTime(endTime!)
                                  );

                                  if(!context.mounted || time == null) {
                                    return;
                                  }

                                  setDialogState(() {
                                    endTime = DateTime(
                                        date.year,
                                        date.month,
                                        date.day,
                                        time.hour,
                                        time.minute
                                    );
                                  });
                                },
                              )
                          ),
                          if (endTime != null)
                            IconButton(
                              onPressed: () {
                                setDialogState(() {
                                  endTime = null;
                                });
                              },
                              icon: const Icon(Icons.close),
                              tooltip: '清除结束时间',
                            )
                        ]
                    ),
                    if(invalidTimeRange)
                      Text(
                        '开始时间不能晚于结束时间！',
                        style: TextStyle(
                            color: Colors.red
                        ),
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
                            onSelected: startTime == null ? null : (selected) {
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
                      '提醒时间必须晚于现在！',
                      style: TextStyle(color: Colors.red),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text('取消'),
                ),
                FilledButton(
                  onPressed: title.trim() == ''
                      || startTime == null
                      || invalidTimeRange
                      || invalidReminder
                      ? null
                      : () {
                    setDialogState(() {
                      validateReminder();
                    });
                    if(invalidReminder) {
                      return;
                    }
                    Navigator.pop(
                        context,
                        EventFormResult(
                          title: title.trim(),
                          startTime: startTime!,
                          endTime: endTime,
                          reminderOffsets: draftReminderOffsets,
                        )
                    );
                  },
                  child: Text(isEditing ? '保存' : '添加'),
                ),
              ],
            );
          },
        );
      }
  );
}