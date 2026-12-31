import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../l10n/l10n.dart';
import 'my_day_screen.dart';

/// Today's tasks in one line, for My Day's row in More (PLAN.md §42, §53.9):
/// the next task not done with its time, else where the day stands. With no
/// task yet, what My Day is for.
String myDayLine(BuildContext context, WidgetRef ref) {
  final l = context.l10n;
  final any = ref.watch(dayTasksProvider.select((b) => b.tasks.isNotEmpty));
  if (!any) return l.myDayDetail;
  final today = todaysTasks(ref);
  if (today.isEmpty) return l.myDayNothingToday;
  final done = today.where((t) => t.done).length;
  if (done == today.length) return l.myDayAllDone;
  // The next one not done that has a time still ahead ("Next"), else the
  // first one not done: its time has passed, or it is waiting for the
  // prayer times ("Still to do").
  final now = ref.watch(clockProvider)();
  final open = today.where((t) => !t.done).toList();
  final ahead = open.where((t) => t.at != null && t.at!.isAfter(now)).firstOrNull;
  final next = ahead ?? open.first;
  final what = ahead != null ? l.myDayNext(next.task.title) : l.myDayStillToDo(next.task.title);
  return '$what · ${taskTimeLabel(context, next.task, next.at)}';
}
