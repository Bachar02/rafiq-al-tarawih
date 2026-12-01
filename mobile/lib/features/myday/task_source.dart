import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/day_tasks.dart';
import '../../data/khatm.dart' show dateOnly;
import '../../data/notify_log.dart' show NotifyTopic;
import '../../l10n/l10n.dart';
import '../../services/notify_actions.dart' show buttonsFor;
import '../../services/reminders.dart';
import '../notifications/notification_planner.dart';
import '../prayer/prayer_controller.dart' show formatClock;
import 'my_day_labels.dart';

/// My Day's reminders (PLAN.md §42, Phase E): a notification at a task's
/// time, only for the tasks the user turned it on for (off by default, task
/// by task). The next [horizonDays] days, the soonest within the alarm
/// budget; the planner moves them on whenever the app is shown or hidden.
///
/// Not a nudge: the user chose each one, so no daily cap and no quiet
/// hours. But nothing during the Taraweeh quiet, nothing for a task already
/// done that day, and nothing for a task tied to a prayer while no place is
/// set (it has no time).
class TaskSource implements NotificationSource {
  TaskSource(this._ref);

  final Ref _ref;

  static const horizonDays = 7;

  @override
  NotificationSourceId get id => NotificationSourceId.tasks;

  @override
  bool get isOn => _ref.read(dayTasksProvider).tasks.any((t) => t.remind);

  @override
  SourceOutput plan(PlanContext context) {
    final l = lookupAppLocalizations(_ref.read(appLocaleProvider));
    return ScheduledOutput(
      ReminderKind.task,
      reminders(context),
      channelName: l.taskChannel,
      buttons: buttonsFor(ReminderKind.task, l),
    );
  }

  List<Reminder> reminders(PlanContext context) {
    final book = _ref.read(dayTasksProvider);
    final reminded = [
      for (final t in book.tasks)
        if (t.remind) t
    ];
    if (reminded.isEmpty) return const [];
    final l = lookupAppLocalizations(_ref.read(appLocaleProvider));
    final prayer = _ref.read(prayerSettingsProvider);
    final wallClock = _ref.read(wallClockProvider);
    final now = context.now;
    final today = dateOnly(now);
    final quiet = context.quietUntil;
    final list = <Reminder>[];
    for (var d = 0; d < horizonDays; d++) {
      final day = DateTime(today.year, today.month, today.day + d);
      final times = prayer.timesOn(day);
      for (final task in reminded) {
        final at = task.timeOn(day, times, wallClock);
        if (at == null || !at.isAfter(now) || book.isDone(task.id, day)) continue;
        if (quiet != null && !at.isAfter(quiet)) continue;
        final time = formatClock(at, l.localeName);
        list.add(Reminder(
          at: at,
          title: task.title,
          body: switch (task.timing) {
            final PrayerTiming timing => '${prayerTimingLabel(l, timing)} · $time',
            ClockTiming() => time,
          },
          payload: myDayPayload,
          topic: NotifyTopic.task(task.id),
        ));
      }
    }
    return list..sort((a, b) => a.at.compareTo(b.at));
  }
}
