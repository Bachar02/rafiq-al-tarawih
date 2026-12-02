/// My Day (PLAN.md §42, Phase E): the user's own tasks, each at a time of
/// the day (relative to a prayer, or on the clock), repeated by a rule, and
/// ticked off day by day.
///
/// Pure: the times are worked out from a day's prayer times handed in, so
/// the same tasks, day and place always give the same times. Without a
/// place, a task tied to a prayer has no time ([DayTask.timeOn] is null):
/// it is shown as unavailable and never reminded; a task on the clock keeps
/// working.
library;

import 'package:flutter/foundation.dart';

import '../core/prayer/prayer_times.dart';
import 'khatm.dart' show dateOnly, daysBetween, parseDayKey;
import 'reading_store.dart' show ReadingLog;

/// When in the day a task comes.
@immutable
sealed class TaskTiming {
  const TaskTiming();

  static TaskTiming? fromJson(Object? json) {
    if (json is! Map) return null;
    switch (json['kind']) {
      case 'prayer':
        final prayer = Prayer.values.asNameMap()[json['prayer']], minutes = json['minutes'];
        if (prayer == null || !prayer.isCalled || minutes is! int || minutes.abs() > PrayerTiming.maxMinutes) {
          return null;
        }
        return PrayerTiming(prayer, minutes: minutes);
      case 'clock':
        final hour = json['hour'], minute = json['minute'];
        if (hour is! int || minute is! int || hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
        return ClockTiming(hour, minute);
    }
    return null;
  }

  Map<String, Object> toJson();
}

/// [minutes] after [prayer] begins (before it when negative): "15 min after
/// Fajr". Needs the prayer times, so a place.
final class PrayerTiming extends TaskTiming {
  const PrayerTiming(this.prayer, {this.minutes = 0})
      : assert(prayer != Prayer.sunrise),
        assert(minutes >= -maxMinutes && minutes <= maxMinutes);

  /// Three hours either way: past that, a time on the clock says it better.
  static const maxMinutes = 180;

  final Prayer prayer;
  final int minutes;

  @override
  Map<String, Object> toJson() => {'kind': 'prayer', 'prayer': prayer.name, 'minutes': minutes};

  @override
  bool operator ==(Object other) => other is PrayerTiming && other.prayer == prayer && other.minutes == minutes;

  @override
  int get hashCode => Object.hash(prayer, minutes);
}

/// At [hour]:[minute] on the phone's clock.
final class ClockTiming extends TaskTiming {
  const ClockTiming(this.hour, this.minute);

  final int hour;
  final int minute;

  @override
  Map<String, Object> toJson() => {'kind': 'clock', 'hour': hour, 'minute': minute};

  @override
  bool operator ==(Object other) => other is ClockTiming && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);
}

/// On which days a task comes.
@immutable
sealed class TaskRepeat {
  const TaskRepeat();

  bool on(DateTime day);

  static TaskRepeat? fromJson(Object? json) {
    if (json is! Map) return null;
    switch (json['kind']) {
      case 'daily':
        return const EveryDay();
      case 'weekdays':
        final days = json['days'];
        if (days is! List || days.isEmpty) return null;
        final set = <int>{};
        for (final d in days) {
          if (d is! int || d < DateTime.monday || d > DateTime.sunday) return null;
          set.add(d);
        }
        return OnWeekdays(set);
      case 'once':
        final day = parseDayKey(json['day']);
        return day == null ? null : Once(day);
    }
    return null;
  }

  Map<String, Object> toJson();
}

final class EveryDay extends TaskRepeat {
  const EveryDay();

  @override
  bool on(DateTime day) => true;

  @override
  Map<String, Object> toJson() => {'kind': 'daily'};

  @override
  bool operator ==(Object other) => other is EveryDay;

  @override
  int get hashCode => (EveryDay).hashCode;
}

/// On these days of the week ([DateTime.monday]..[DateTime.sunday]).
final class OnWeekdays extends TaskRepeat {
  OnWeekdays(Set<int> days) : days = Set.unmodifiable(days) {
    assert(days.isNotEmpty && days.every((d) => d >= DateTime.monday && d <= DateTime.sunday));
  }

  final Set<int> days;

  @override
  bool on(DateTime day) => days.contains(day.weekday);

  @override
  Map<String, Object> toJson() => {'kind': 'weekdays', 'days': (days.toList()..sort())};

  @override
  bool operator ==(Object other) => other is OnWeekdays && setEquals(other.days, days);

  @override
  int get hashCode => Object.hashAllUnordered(days);
}

/// On one day only.
final class Once extends TaskRepeat {
  Once(DateTime day) : day = dateOnly(day);

  final DateTime day;

  @override
  bool on(DateTime day) => dateOnly(day) == this.day;

  @override
  Map<String, Object> toJson() => {'kind': 'once', 'day': ReadingLog.dayKey(day)};

  @override
  bool operator ==(Object other) => other is Once && other.day == day;

  @override
  int get hashCode => day.hashCode;
}

/// One task of the user's day.
@immutable
class DayTask {
  const DayTask({
    required this.id,
    required this.title,
    required this.timing,
    this.repeat = const EveryDay(),
    this.remind = false,
  });

  /// Stable, unique in the book: what the day's ticks refer to.
  final String id;
  final String title;
  final TaskTiming timing;
  final TaskRepeat repeat;

  /// A notification at its time. Off unless the user turns it on (the
  /// owner's decision), task by task.
  final bool remind;

  static const maxTitleLength = 80;

  /// [raw] trimmed, its spaces and lines folded, cut to [maxTitleLength].
  static String cleanTitle(String raw) {
    final folded = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    return folded.length <= maxTitleLength ? folded : folded.substring(0, maxTitleLength).trimRight();
  }

  /// Tied to a prayer: needs the prayer times.
  bool get needsPlace => timing is PrayerTiming;

  /// The day it was added, read from its id (`t` and the clock's
  /// microseconds in base 36, as My Day makes them); null for any other id.
  /// My Day's week shows nothing planned before it.
  DateTime? get addedOn {
    if (!RegExp(r'^t[0-9a-z]{8,14}$').hasMatch(id)) return null;
    final micros = int.tryParse(id.substring(1), radix: 36);
    if (micros == null) return null;
    final at = DateTime.fromMicrosecondsSinceEpoch(micros);
    return at.year < 2020 || at.year > 2200 ? null : dateOnly(at);
  }

  /// When it comes on [day] (local time), from that day's [prayers] (null
  /// without a place), turned to the phone's clock by [wallClock]. Null when
  /// it does not come that day, or comes after a prayer and no times are
  /// known.
  DateTime? timeOn(DateTime day, PrayerDay? prayers, DateTime Function(DateTime utc) wallClock) {
    if (!repeat.on(day)) return null;
    return clockTimeOn(day, prayers, wallClock);
  }

  /// Its time on [day] whatever the repeat rule (see [timeOn]).
  DateTime? clockTimeOn(DateTime day, PrayerDay? prayers, DateTime Function(DateTime utc) wallClock) =>
      switch (timing) {
        ClockTiming(:final hour, :final minute) => DateTime(day.year, day.month, day.day, hour, minute),
        PrayerTiming(:final prayer, :final minutes) =>
          prayers == null ? null : wallClock(prayers.at(prayer)).add(Duration(minutes: minutes)),
      };

  DayTask copyWith({String? title, TaskTiming? timing, TaskRepeat? repeat, bool? remind}) => DayTask(
        id: id,
        title: title ?? this.title,
        timing: timing ?? this.timing,
        repeat: repeat ?? this.repeat,
        remind: remind ?? this.remind,
      );

  Map<String, Object> toJson() => {
        'id': id,
        'title': title,
        'timing': timing.toJson(),
        'repeat': repeat.toJson(),
        if (remind) 'remind': true,
      };

  static DayTask? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'], title = json['title'], remind = json['remind'] ?? false;
    final timing = TaskTiming.fromJson(json['timing']), repeat = TaskRepeat.fromJson(json['repeat']);
    if (id is! String || id.isEmpty || title is! String || remind is! bool || timing == null || repeat == null) {
      return null;
    }
    final clean = cleanTitle(title);
    if (clean.isEmpty) return null;
    return DayTask(id: id, title: clean, timing: timing, repeat: repeat, remind: remind);
  }

  @override
  bool operator ==(Object other) =>
      other is DayTask &&
      other.id == id &&
      other.title == title &&
      other.timing == timing &&
      other.repeat == repeat &&
      other.remind == remind;

  @override
  int get hashCode => Object.hash(id, title, timing, repeat, remind);
}

/// A task on a given day: its time there (null: tied to a prayer with no
/// place set) and whether it is done.
typedef ScheduledTask = ({DayTask task, DateTime? at, bool done});

/// The user's tasks and what was done on each day. Immutable.
@immutable
class DayTasks {
  DayTasks({List<DayTask> tasks = const [], Map<String, Set<String>> done = const {}})
      : tasks = List.unmodifiable(tasks),
        done = Map.unmodifiable({for (final e in done.entries) e.key: Set<String>.unmodifiable(e.value)});

  static final empty = DayTasks();

  /// In the order the user added them.
  final List<DayTask> tasks;

  /// By day (`yyyy-mm-dd`, [ReadingLog.dayKey]): the ids of the tasks done.
  final Map<String, Set<String>> done;

  /// More than a day can hold; the screen stops offering to add.
  static const maxTasks = 40;

  /// Days of ticks kept: enough to look back, small enough to stay light.
  static const keepDays = 60;

  bool get isFull => tasks.length >= maxTasks;

  DayTask? byId(String id) {
    for (final t in tasks) {
      if (t.id == id) return t;
    }
    return null;
  }

  bool isDone(String id, DateTime day) => done[ReadingLog.dayKey(day)]?.contains(id) ?? false;

  /// The tasks of [day], by time; those with no time (a prayer, no place)
  /// last, in the order they were added.
  List<ScheduledTask> on(DateTime day, PrayerDay? prayers, DateTime Function(DateTime utc) wallClock) {
    final list = [
      for (final t in tasks)
        if (t.repeat.on(day)) (task: t, at: t.timeOn(day, prayers, wallClock), done: isDone(t.id, day)),
    ];
    final order = {for (final (i, t) in tasks.indexed) t.id: i};
    list.sort((a, b) {
      final x = a.at, y = b.at;
      if (x == null || y == null) {
        if (x != null) return -1;
        if (y != null) return 1;
        return order[a.task.id]! - order[b.task.id]!;
      }
      final c = x.compareTo(y);
      return c != 0 ? c : order[a.task.id]! - order[b.task.id]!;
    });
    return list;
  }

  /// The tasks that do not come on [today]: other days of the week, and
  /// one-day tasks still ahead. A one-day task whose day has passed is not
  /// shown (and goes at the next change).
  List<DayTask> notOn(DateTime today) => [
        for (final t in tasks)
          if (!t.repeat.on(today) && !(t.repeat is Once && (t.repeat as Once).day.isBefore(dateOnly(today)))) t,
      ];

  /// [task] added, or put in place of the task with its id.
  DayTasks withTask(DayTask task, {required DateTime today}) {
    final i = tasks.indexWhere((t) => t.id == task.id);
    final next = [...tasks];
    if (i < 0) {
      next.add(task);
    } else {
      next[i] = task;
    }
    return DayTasks(tasks: next, done: done)._pruned(today);
  }

  DayTasks withoutTask(String id, {required DateTime today}) => DayTasks(
        tasks: [
          for (final t in tasks)
            if (t.id != id) t
        ],
        done: {for (final e in done.entries) e.key: e.value.where((i) => i != id).toSet()},
      )._pruned(today);

  /// [id] ticked (or not) on [day].
  DayTasks withDone(String id, DateTime day, bool isDone, {required DateTime today}) {
    final key = ReadingLog.dayKey(day);
    final ids = {...?done[key]};
    isDone ? ids.add(id) : ids.remove(id);
    return DayTasks(tasks: tasks, done: {...done, key: ids})._pruned(today);
  }

  /// Without the ticks older than [keepDays] or of tasks that are gone,
  /// empty days, and one-day tasks whose day has passed.
  DayTasks _pruned(DateTime today) {
    final kept = [
      for (final t in tasks)
        if (!(t.repeat is Once && (t.repeat as Once).day.isBefore(dateOnly(today)))) t,
    ];
    final ids = {for (final t in kept) t.id};
    final days = <String, Set<String>>{};
    for (final e in done.entries) {
      final day = parseDayKey(e.key);
      if (day == null || daysBetween(day, today) >= keepDays || daysBetween(day, today) < -1) continue;
      final left = e.value.where(ids.contains).toSet();
      if (left.isNotEmpty) days[e.key] = left;
    }
    return DayTasks(tasks: kept, done: days);
  }

  Map<String, Object> toJson() => {
        'v': 1,
        'tasks': [for (final t in tasks) t.toJson()],
        'done': {
          for (final e in done.entries)
            if (e.value.isNotEmpty) e.key: (e.value.toList()..sort()),
        },
      };

  /// Null if [json] is not a version 1 record. Tasks or days that cannot be
  /// read are left out, and [dropped] is called: the store keeps the
  /// original aside before anything is written over it.
  static DayTasks? fromJson(Object? json, {VoidCallback? dropped}) {
    if (json is! Map || json['v'] != 1) return null;
    final rawTasks = json['tasks'], rawDone = json['done'] ?? const {};
    if (rawTasks is! List || rawDone is! Map) return null;
    final tasks = <DayTask>[];
    final seen = <String>{};
    for (final raw in rawTasks) {
      final task = DayTask.fromJson(raw);
      if (task == null || !seen.add(task.id)) {
        dropped?.call();
        continue;
      }
      tasks.add(task);
    }
    final done = <String, Set<String>>{};
    for (final e in rawDone.entries) {
      final list = e.value;
      if (parseDayKey(e.key) == null || list is! List) {
        dropped?.call();
        continue;
      }
      done[e.key as String] = {
        for (final id in list)
          if (id is String) id
      };
    }
    return DayTasks(tasks: tasks, done: done);
  }

  @override
  bool operator ==(Object other) =>
      other is DayTasks &&
      listEquals(other.tasks, tasks) &&
      mapEquals({for (final e in other.done.entries) e.key: (e.value.toList()..sort()).join(',')},
          {for (final e in done.entries) e.key: (e.value.toList()..sort()).join(',')});

  @override
  int get hashCode => Object.hash(Object.hashAll(tasks), done.length);
}
