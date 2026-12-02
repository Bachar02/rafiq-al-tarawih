import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../app/components/notice.dart';
import '../../app/components/settings_group.dart';
import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../data/day_tasks.dart';
import '../../data/khatm.dart' show dateOnly;
import '../../l10n/l10n.dart';
import '../prayer/adhan_sync.dart' show AdhanStatus;
import '../prayer/prayer_screen.dart' show clockLabel;
import '../notifications/notification_planner.dart' show NotificationSourceId;
import 'my_day_labels.dart';
import 'my_day_week.dart';
import 'task_edit_screen.dart';

/// Today's tasks for a screen: by time, each with its time on this day
/// (null: tied to a prayer and no place is set) and whether it is done.
List<ScheduledTask> todaysTasks(WidgetRef ref) {
  final now = ref.watch(clockProvider)();
  final times = ref.watch(prayerSettingsProvider).timesOn(now);
  return ref.watch(dayTasksProvider).on(dateOnly(now), times, ref.watch(wallClockProvider));
}

/// "Fajr + 15 min · 5:42", "21:00", "15 min after Fajr · Needs the prayer
/// times": a task's time on a day, as a row shows it.
String taskTimeLabel(BuildContext context, DayTask task, DateTime? at) {
  final l = context.l10n;
  return switch (task.timing) {
    final PrayerTiming timing =>
      '${prayerTimingLabel(l, timing)} · ${at == null ? l.taskUnavailable : clockLabel(context, at)}',
    ClockTiming(:final hour, :final minute) => clockLabel(context, at ?? DateTime(2000, 1, 1, hour, minute)),
  };
}

/// The first day of the week where the user lives, as [DateTime.weekday].
int firstWeekday(BuildContext context) {
  final index = MaterialLocalizations.of(context).firstDayOfWeekIndex; // 0: Sunday
  return index == 0 ? DateTime.sunday : index;
}

/// My Day (PLAN.md §42, Phase E): today's tasks to tick off, the tasks of
/// other days, and adding or editing one. Without a place, the tasks tied
/// to a prayer wait (no time, no tick, no reminder); those on the clock
/// keep working.
class MyDayScreen extends ConsumerStatefulWidget {
  const MyDayScreen({super.key});

  @override
  ConsumerState<MyDayScreen> createState() => _MyDayScreenState();
}

class _MyDayScreenState extends ConsumerState<MyDayScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Back after midnight, or from the phone's settings: today, and what
    // Android allows, may have changed.
    _lifecycle = AppLifecycleListener(onResume: () {
      if (!mounted) return;
      ref.invalidate(adhanStatusProvider);
      setState(() {});
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _edit(DayTask? task) async {
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l10n;
    final result = await AppRoutes.taskEdit(context, task: task);
    if (result case TaskEditDeleted(:final task)) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(l.taskDeleted),
          action: SnackBarAction(label: l.undo, onPressed: () => ref.read(dayTasksProvider.notifier).save(task)),
        ));
    }
  }

  Future<void> _setDone(DayTask task, bool done) async {
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l10n;
    if (!await ref.read(dayTasksProvider.notifier).setDone(task.id, done)) {
      messenger.showSnackBar(SnackBar(content: Text(l.taskNotSaved)));
    }
  }

  Future<void> _allowAlarms() async {
    try {
      await ref.read(remindersProvider).requestExact();
    } catch (_) {
      // No such setting on this phone.
    }
    ref.invalidate(adhanStatusProvider);
    await ref.read(notificationPlannerProvider).sync(only: const {NotificationSourceId.tasks});
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final book = ref.watch(dayTasksProvider);
    final now = ref.watch(clockProvider)();
    final today = todaysTasks(ref);
    final others = book.notOn(now);
    final noPlace = ref.watch(prayerSettingsProvider.select((s) => s.place == null));
    final reminded = book.tasks.any((t) => t.remind);
    final AdhanStatus? status = reminded ? ref.watch(adhanStatusProvider).value : null;
    final done = today.where((t) => t.done).length;
    final firstDay = firstWeekday(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.myDay),
        actions: [
          IconButton(
            tooltip: book.isFull ? l.taskFull(DayTasks.maxTasks) : l.taskAdd,
            onPressed: book.isFull ? null : () => _edit(null),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(RubricSpace.gutter, RubricSpace.s2, RubricSpace.gutter, RubricSpace.s8),
        children: [
          if (book.tasks.isEmpty) ...[
            const SizedBox(height: RubricSpace.s4),
            Semantics(
              header: true,
              child: Text(l.myDayIntroTitle, style: RubricText.sheetTitle.copyWith(color: c.ink)),
            ),
            const SizedBox(height: RubricSpace.s2),
            Text(l.myDayIntroBody, style: RubricText.label.copyWith(color: c.inkSecondary)),
            const SizedBox(height: RubricSpace.s6),
            FilledButton.icon(
              onPressed: () => _edit(null),
              icon: const Icon(Icons.add, size: 20),
              label: Text(l.taskAdd),
            ),
          ] else ...[
            if (noPlace && book.tasks.any((t) => t.needsPlace)) ...[
              const SizedBox(height: RubricSpace.s2),
              Notice(
                icon: Icons.location_off_outlined,
                title: l.taskNeedsPlaceTitle,
                body: l.taskNeedsPlaceBody,
                actionLabel: l.taskSetPlace,
                onAction: () => AppRoutes.prayer(context),
              ),
            ],
            if (status != null && !status.allowed) ...[
              const SizedBox(height: RubricSpace.s2),
              Notice(icon: Icons.notifications_off_outlined, title: l.adhanBlockedTitle, body: l.reminderBlocked),
            ] else if (status != null && !status.exact) ...[
              const SizedBox(height: RubricSpace.s2),
              Notice(
                icon: Icons.schedule,
                title: l.taskRemindersLateTitle,
                body: l.taskRemindersLateBody,
                actionLabel: l.adhanAllowAlarms,
                onAction: _allowAlarms,
              ),
            ],
            // The last seven days (PLAN.md §44, D12).
            MyDayWeek(book: book, today: now),
            RubricGroup(
              label: DateFormat.MMMMEEEEd(l.localeName).format(now),
              children: [
                if (today.isEmpty)
                  RubricRow(label: l.myDayNothingToday, enabled: false)
                else
                  for (final t in today)
                    _TaskRow(
                      key: ValueKey('task-${t.task.id}'),
                      task: t.task,
                      time: taskTimeLabel(context, t.task, t.at),
                      done: t.done,
                      available: t.at != null,
                      onDone: (done) => _setDone(t.task, done),
                      onTap: () => _edit(t.task),
                    ),
              ],
            ),
            if (today.isNotEmpty) ...[
              const SizedBox(height: RubricSpace.s2),
              Semantics(
                liveRegion: true,
                child: Text(
                  done == today.length ? l.myDayAllDone : l.myDayProgress(done, today.length),
                  style: RubricText.caption.copyWith(color: c.inkSecondary),
                ),
              ),
            ],
            if (others.isNotEmpty)
              RubricGroup(
                label: l.myDayOtherDays,
                children: [
                  for (final task in others)
                    RubricRow(
                      key: ValueKey('task-${task.id}'),
                      label: task.title,
                      detail: '${_timing(l, task.timing)} · ${repeatLabel(l, task.repeat, firstDay: firstDay)}',
                      trailing: task.remind
                          ? Icon(Icons.notifications_active_outlined, size: 20, color: c.inkSecondary)
                          : null,
                      onTap: () => _edit(task),
                    ),
                ],
              ),
          ],
        ],
      ),
    );
  }

  String _timing(AppLocalizations l, TaskTiming timing) => switch (timing) {
        final PrayerTiming t => prayerTimingLabel(l, t),
        ClockTiming(:final hour, :final minute) => clockLabel(context, DateTime(2000, 1, 1, hour, minute)),
      };
}

/// One of today's tasks: its tick, its title and time, and a bell when it
/// is reminded. A tap elsewhere on the row edits it. Done: struck through,
/// in `ink-secondary`. Waiting for the prayer times: no tick.
class _TaskRow extends StatelessWidget {
  const _TaskRow({
    super.key,
    required this.task,
    required this.time,
    required this.done,
    required this.available,
    required this.onDone,
    required this.onTap,
  });

  final DayTask task;
  final String time;
  final bool done;
  final bool available;
  final ValueChanged<bool> onDone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final titleStyle = RubricText.label.copyWith(
      color: done || !available ? c.inkSecondary : c.ink,
      decoration: done ? TextDecoration.lineThrough : null,
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: RubricSpace.s1),
            child: Checkbox(
              value: done,
              semanticLabel: task.title,
              onChanged: available ? (v) => onDone(v ?? false) : null,
            ),
          ),
          Expanded(
            child: MergeSemantics(
              child: Semantics(
                onTapHint: l.hintEditTask,
                child: InkWell(
                  onTap: onTap,
                  highlightColor: c.surfaceRaised,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(0, RubricSpace.s2, RubricSpace.s4, RubricSpace.s2),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(task.title, style: titleStyle),
                              Text(time, style: RubricText.caption.copyWith(color: c.inkSecondary)),
                            ],
                          ),
                        ),
                        if (task.remind) ...[
                          const SizedBox(width: RubricSpace.s3),
                          Icon(
                            Icons.notifications_active_outlined,
                            size: 20,
                            color: c.inkSecondary,
                            semanticLabel: l.taskRemind,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
