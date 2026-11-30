import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../app/components/choice_sheet.dart';
import '../../app/components/settings_group.dart';
import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../core/prayer/prayer_times.dart';
import '../../data/day_tasks.dart';
import '../../data/khatm.dart' show dateOnly;
import '../../l10n/l10n.dart';
import '../prayer/prayer_controller.dart' show prayerName;
import '../prayer/prayer_screen.dart' show clockLabel;
import 'my_day_labels.dart';
import 'my_day_screen.dart' show firstWeekday;

/// What the editor did.
sealed class TaskEditResult {
  const TaskEditResult();
}

final class TaskEditSaved extends TaskEditResult {
  const TaskEditSaved(this.task);
  final DayTask task;
}

/// [task] was deleted: the screen offers to undo.
final class TaskEditDeleted extends TaskEditResult {
  const TaskEditDeleted(this.task);
  final DayTask task;
}

enum _Repeat { daily, weekdays, once }

/// Adding or editing a task of My Day (PLAN.md §42, Phase E): its title,
/// its time (around a prayer, or on the clock), on which days, and whether
/// to be reminded (off unless turned on). The editor saves the task itself
/// and closes only once it is kept.
class TaskEditScreen extends ConsumerStatefulWidget {
  const TaskEditScreen({super.key, this.task});

  /// Null: a new task.
  final DayTask? task;

  @override
  ConsumerState<TaskEditScreen> createState() => _TaskEditScreenState();
}

class _TaskEditScreenState extends ConsumerState<TaskEditScreen> {
  late final _title = TextEditingController(text: widget.task?.title ?? '');
  late bool _aroundPrayer;
  Prayer _prayer = Prayer.fajr;
  int _minutes = 0;
  int _hour = 8;
  int _minute = 0;
  _Repeat _repeat = _Repeat.daily;
  Set<int> _days = {};
  late DateTime _onceDay;
  bool _remind = false;
  bool _saving = false;

  DateTime get _today => dateOnly(ref.read(clockProvider)());

  bool get _hasPlace => ref.read(prayerSettingsProvider).place != null;

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    _onceDay = _today;
    _aroundPrayer = task == null ? _hasPlace : task.needsPlace;
    switch (task?.timing) {
      case PrayerTiming(:final prayer, :final minutes):
        _prayer = prayer;
        _minutes = minutes;
      case ClockTiming(:final hour, :final minute):
        _hour = hour;
        _minute = minute;
      case null:
        break;
    }
    switch (task?.repeat) {
      case OnWeekdays(:final days):
        _repeat = _Repeat.weekdays;
        _days = {...days};
      case Once(:final day):
        _repeat = _Repeat.once;
        _onceDay = day;
      case EveryDay() || null:
        break;
    }
    _remind = task?.remind ?? false;
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  TaskTiming get _timing => _aroundPrayer ? PrayerTiming(_prayer, minutes: _minutes) : ClockTiming(_hour, _minute);

  TaskRepeat get _taskRepeat => switch (_repeat) {
        _Repeat.daily => const EveryDay(),
        _Repeat.weekdays => OnWeekdays(_days),
        _Repeat.once => Once(_onceDay),
      };

  bool _canSave(String title) =>
      !_saving && DayTask.cleanTitle(title).isNotEmpty && (_repeat != _Repeat.weekdays || _days.isNotEmpty);

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l10n;
    final controller = ref.read(dayTasksProvider.notifier);
    final task = DayTask(
      id: widget.task?.id ?? controller.newId(),
      title: DayTask.cleanTitle(_title.text),
      timing: _timing,
      repeat: _taskRepeat,
      remind: _remind,
    );
    setState(() => _saving = true);
    final ok = await controller.save(task);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, TaskEditSaved(task));
    } else {
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(l.taskNotSaved)));
    }
  }

  Future<void> _delete() async {
    final task = widget.task!;
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l10n;
    setState(() => _saving = true);
    final ok = await ref.read(dayTasksProvider.notifier).delete(task.id);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, TaskEditDeleted(task));
    } else {
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(l.taskNotSaved)));
    }
  }

  /// Turning the reminder on asks for permission to notify first; refused,
  /// it stays off and says where to allow it.
  Future<void> _setRemind(bool on) async {
    if (!on) return setState(() => _remind = false);
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l10n;
    bool allowed;
    try {
      allowed = await ref.read(remindersProvider).requestPermission();
    } catch (_) {
      allowed = false;
    }
    if (!mounted) return;
    if (!allowed) {
      messenger.showSnackBar(SnackBar(content: Text(l.reminderBlocked)));
      return;
    }
    setState(() => _remind = true);
  }

  Future<void> _choosePrayer() async {
    final l = context.l10n;
    final prayer = await showChoiceSheet<Prayer>(
      context,
      title: l.taskPrayer,
      options: Prayer.called,
      current: _prayer,
      label: (p) => prayerName(l, p),
    );
    if (prayer != null) setState(() => _prayer = prayer);
  }

  Future<void> _chooseOffset() async {
    final l = context.l10n;
    final minutes = await showChoiceSheet<int>(
      context,
      title: l.taskOffset,
      options: taskOffsets,
      current: _minutes,
      label: (m) => taskOffsetLabel(l, m),
    );
    if (minutes != null) setState(() => _minutes = minutes);
  }

  Future<void> _chooseTime() async {
    final time = await showTimePicker(context: context, initialTime: TimeOfDay(hour: _hour, minute: _minute));
    if (time != null) {
      setState(() {
        _hour = time.hour;
        _minute = time.minute;
      });
    }
  }

  Future<void> _chooseRepeat() async {
    final l = context.l10n;
    final repeat = await showChoiceSheet<_Repeat>(
      context,
      title: l.taskRepeat,
      options: _Repeat.values,
      current: _repeat,
      label: (r) => _repeatName(l, r),
    );
    if (repeat == null) return;
    setState(() {
      _repeat = repeat;
      if (repeat == _Repeat.weekdays && _days.isEmpty) _days = {_today.weekday};
    });
  }

  Future<void> _chooseDay() async {
    final today = _today;
    final day = await showDatePicker(
      context: context,
      initialDate: _onceDay.isBefore(today) ? today : _onceDay,
      firstDate: today,
      lastDate: DateTime(today.year + 1, today.month, today.day),
    );
    if (day != null) setState(() => _onceDay = dateOnly(day));
  }

  Future<void> _setPlace() async {
    await AppRoutes.prayer(context);
    if (mounted) setState(() {});
  }

  static String _repeatName(AppLocalizations l, _Repeat r) => switch (r) {
        _Repeat.daily => l.taskEveryDay,
        _Repeat.weekdays => l.taskSomeDays,
        _Repeat.once => l.taskOneDay,
      };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final hasPlace = ref.watch(prayerSettingsProvider.select((s) => s.place != null));
    // A task already around a prayer keeps the choice open without a place.
    final canPrayer = hasPlace || (widget.task?.needsPlace ?? false);
    final now = ref.watch(clockProvider)();
    final times = ref.watch(prayerSettingsProvider).timesOn(now);
    final todayAt = _aroundPrayer && times != null
        ? ref.watch(wallClockProvider)(times.at(_prayer)).add(Duration(minutes: _minutes))
        : null;
    final first = firstWeekday(context);
    Widget check(bool on) => on ? Icon(Icons.check, color: c.ink, size: 20) : const SizedBox(width: 20);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.task == null ? l.taskNew : l.taskEdit),
        actions: [
          ValueListenableBuilder(
            valueListenable: _title,
            builder: (context, value, _) => TextButton(
              onPressed: _canSave(value.text) ? _save : null,
              child: Text(l.taskSave),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(RubricSpace.gutter, RubricSpace.s4, RubricSpace.gutter, RubricSpace.s8),
        children: [
          TextField(
            key: const ValueKey('task-title'),
            controller: _title,
            autofocus: widget.task == null,
            maxLength: DayTask.maxTitleLength,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(hintText: l.taskTitleHint),
          ),
          RubricGroup(
            label: l.taskWhen,
            children: [
              RubricRow(
                key: const ValueKey('task-around-prayer'),
                label: l.taskAroundPrayer,
                detail: canPrayer ? null : l.taskPrayerNeedsPlace,
                selected: _aroundPrayer,
                enabled: canPrayer,
                trailing: check(_aroundPrayer),
                onTap: () => setState(() => _aroundPrayer = true),
              ),
              RubricRow(
                key: const ValueKey('task-at-time'),
                label: l.taskAtSetTime,
                selected: !_aroundPrayer,
                trailing: check(!_aroundPrayer),
                onTap: () => setState(() => _aroundPrayer = false),
              ),
            ],
          ),
          if (!canPrayer)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(onPressed: _setPlace, child: Text(l.taskSetPlace)),
            ),
          const SizedBox(height: RubricSpace.s3),
          RubricGroup(
            children: [
              if (_aroundPrayer) ...[
                RubricRow(label: l.taskPrayer, value: prayerName(l, _prayer), onTap: _choosePrayer),
                RubricRow(
                  label: l.taskOffset,
                  value: taskOffsetLabel(l, _minutes),
                  detail: todayAt == null
                      ? (hasPlace ? null : l.taskUnavailable)
                      : l.taskTodayAt(clockLabel(context, todayAt)),
                  onTap: _chooseOffset,
                ),
              ] else
                RubricRow(
                  label: l.taskTime,
                  value: clockLabel(context, DateTime(2000, 1, 1, _hour, _minute)),
                  onTap: _chooseTime,
                ),
            ],
          ),
          RubricGroup(
            label: l.taskRepeat,
            children: [
              RubricRow(label: l.taskRepeat, value: _repeatName(l, _repeat), onTap: _chooseRepeat),
              if (_repeat == _Repeat.weekdays)
                Semantics(
                  label: l.taskDays,
                  container: true,
                  child: Padding(
                    padding: const EdgeInsets.all(RubricSpace.s3),
                    child: Wrap(
                      spacing: RubricSpace.s2,
                      runSpacing: RubricSpace.s2,
                      children: [
                        for (var i = 0; i < 7; i++)
                          Builder(builder: (context) {
                            final day = (first - 1 + i) % 7 + 1;
                            return FilterChip(
                              key: ValueKey('task-day-$day'),
                              label: Text(weekdayShort(l.localeName, day)),
                              selected: _days.contains(day),
                              onSelected: (on) => setState(() => on ? _days.add(day) : _days.remove(day)),
                            );
                          }),
                      ],
                    ),
                  ),
                ),
              if (_repeat == _Repeat.once)
                RubricRow(
                  label: l.taskDay,
                  value: DateFormat.MMMEd(l.localeName).format(_onceDay),
                  onTap: _chooseDay,
                ),
            ],
          ),
          const SizedBox(height: RubricSpace.s6),
          RubricGroup(
            children: [
              RubricRow(
                key: const ValueKey('task-remind'),
                label: l.taskRemind,
                detail: l.taskRemindDetail,
                onTap: () => _setRemind(!_remind),
                trailing: Switch(value: _remind, onChanged: _setRemind),
              ),
            ],
          ),
          if (widget.task != null) ...[
            const SizedBox(height: RubricSpace.s4),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: _saving ? null : _delete,
                icon: Icon(Icons.delete_outline, size: 20, color: c.ink),
                label: Text(l.taskDelete),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
