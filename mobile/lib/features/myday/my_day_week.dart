import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../app/components/settings_group.dart';
import '../../app/theme.dart';
import '../../data/day_tasks.dart';
import '../../data/khatm.dart' show dateOnly;
import '../../l10n/l10n.dart';

/// What a day of the week shows for a task: done (a filled dot), planned
/// and not done (an empty one), or nothing (not one of its days).
enum WeekMark { done, planned, none }

/// The last [days] days to [today] (oldest first) and, for each task that
/// had something in them, its mark on each (PLAN.md §44, D12). A task is
/// planned on the days its repeat names, from the day it was added; a tick
/// shows whatever the rule says now.
({List<DateTime> days, List<({DayTask task, List<WeekMark> marks})> rows}) weekOf(
  DayTasks book,
  DateTime today, {
  int days = 7,
}) {
  final last = dateOnly(today);
  final list = [for (var i = days - 1; i >= 0; i--) DateTime(last.year, last.month, last.day - i)];
  final rows = <({DayTask task, List<WeekMark> marks})>[];
  for (final task in book.tasks) {
    final since = task.addedOn;
    final marks = [
      for (final day in list)
        if (book.isDone(task.id, day))
          WeekMark.done
        else if (task.repeat.on(day) && (since == null || !day.isBefore(since)))
          WeekMark.planned
        else
          WeekMark.none,
    ];
    if (marks.any((m) => m != WeekMark.none)) rows.add((task: task, marks: marks));
  }
  return (days: list, rows: rows);
}

/// "This week" at the top of My Day (PLAN.md §44, D12): the last seven
/// days, one row per task. Gentle by design: no colour for a day not done,
/// no counts or percentages, no word for what was not done.
class MyDayWeek extends StatelessWidget {
  const MyDayWeek({super.key, required this.book, required this.today});

  final DayTasks book;
  final DateTime today;

  /// One day's column: wide enough for a dot and its touch-free label.
  static const _cell = 28.0;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final week = weekOf(book, today);
    if (week.rows.isEmpty) return const SizedBox.shrink();
    final narrow = DateFormat('EEEEE', l.localeName);
    final full = DateFormat.EEEE(l.localeName);
    Widget cells(List<Widget> children) => Row(mainAxisSize: MainAxisSize.min, children: children);
    return RubricGroup(
      label: l.myDayWeek,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(RubricSpace.s4, RubricSpace.s3, RubricSpace.s3, RubricSpace.s3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ExcludeSemantics(
                child: Row(
                  children: [
                    const Spacer(),
                    cells([
                      for (final day in week.days)
                        SizedBox(
                          width: _cell,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              narrow.format(day),
                              style: RubricText.caption.copyWith(
                                color: day == week.days.last ? c.ink : c.inkSecondary,
                                fontWeight: day == week.days.last ? FontWeight.w600 : null,
                              ),
                            ),
                          ),
                        ),
                    ]),
                  ],
                ),
              ),
              for (final row in week.rows)
                MergeSemantics(
                  child: Semantics(
                    label: [
                      row.task.title,
                      for (final (i, m) in row.marks.indexed)
                        if (m != WeekMark.none)
                          m == WeekMark.done
                              ? l.myDayWeekDone(full.format(week.days[i]))
                              : l.myDayWeekPlanned(full.format(week.days[i])),
                    ].join('. '),
                    child: ExcludeSemantics(
                      child: Padding(
                        padding: const EdgeInsets.only(top: RubricSpace.s2),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(row.task.title, style: RubricText.label.copyWith(color: c.ink)),
                            ),
                            const SizedBox(width: RubricSpace.s2),
                            cells([
                              for (final m in row.marks) SizedBox(width: _cell, child: Center(child: _Dot(m))),
                            ]),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: RubricSpace.s3),
              Text(l.myDayWeekLegend, style: RubricText.caption.copyWith(color: c.inkSecondary)),
            ],
          ),
        ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.mark);

  final WeekMark mark;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return switch (mark) {
      WeekMark.none => const SizedBox(width: 10, height: 10),
      WeekMark.done => Container(
          key: const ValueKey('week-done'),
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: c.ink, shape: BoxShape.circle),
        ),
      WeekMark.planned => Container(
          key: const ValueKey('week-planned'),
          width: 10,
          height: 10,
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: c.inkSecondary, width: 1.5)),
        ),
    };
  }
}
