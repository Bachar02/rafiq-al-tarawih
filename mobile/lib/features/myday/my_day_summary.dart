import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/components/settings_group.dart';
import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../l10n/l10n.dart';
import 'my_day_screen.dart';

/// Today's tasks in one row, for the Prayer Times screen (PLAN.md §42,
/// Phase E): the next task not done, and how many are done. A tap opens My
/// Day. With no task yet, what My Day is for.
class MyDaySummary extends ConsumerWidget {
  const MyDaySummary({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final any = ref.watch(dayTasksProvider.select((b) => b.tasks.isNotEmpty));
    final now = ref.watch(clockProvider)();
    final today = todaysTasks(ref);
    final done = today.where((t) => t.done).length;
    final String label;
    String? detail;
    if (!any) {
      label = l.myDayIntroTitle;
    } else if (today.isEmpty) {
      label = l.myDayNothingToday;
    } else if (done == today.length) {
      label = l.myDayAllDone;
    } else {
      // The next one not done that has a time still ahead ("Next"), else
      // the first one not done: its time has passed, or it is waiting for
      // the prayer times ("Still to do").
      final open = today.where((t) => !t.done).toList();
      final ahead = open.where((t) => t.at != null && t.at!.isAfter(now)).firstOrNull;
      final next = ahead ?? open.first;
      label = ahead != null ? l.myDayNext(next.task.title) : l.myDayStillToDo(next.task.title);
      detail = '${taskTimeLabel(context, next.task, next.at)} · ${l.myDayProgress(done, today.length)}';
    }
    return RubricGroup(
      label: l.myDay,
      children: [
        RubricRow(
          key: const ValueKey('my-day-summary'),
          label: label,
          detail: detail,
          trailing: Icon(Icons.chevron_right, color: c.inkSecondary),
          onTap: () => AppRoutes.myDay(context),
        ),
      ],
    );
  }
}
