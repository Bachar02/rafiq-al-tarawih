/// The pages that made a full day of Quran, day by day (PLAN.md §52): each
/// day keeps the target it had, so raising the goal or starting a khatm
/// does not dim the days before it in the heart's light.
///
/// Today's target is the khatm's, else the daily goal; it is written here
/// whenever it changes, and once the day is past it stays as it was.
library;

import 'package:flutter/foundation.dart';

import 'khatm.dart' show KhatmPlan, dateOnly, daysBetween, parseDayKey;
import 'reading_store.dart' show ReadingLog;

@immutable
class QuranTargets {
  QuranTargets({Map<String, int> days = const {}, required this.before}) : days = Map.unmodifiable(days);

  /// As the reading log.
  static const keepDays = 400;

  /// Pages for a full day, by day (`yyyy-mm-dd`).
  final Map<String, int> days;

  /// A day with no target of its own (before targets were kept, or from a
  /// backup made before them): the daily goal when the app began keeping
  /// them, the best it knows of those days.
  final int before;

  int? on(DateTime day) => days[ReadingLog.dayKey(day)];

  /// The first record, from what the app knows now: every past day with
  /// pages read gets the target it most likely had: within the active
  /// [khatm], the khatm's target that morning ([KhatmPlan.targetOn]), else
  /// [goal]. [before] is [goal].
  factory QuranTargets.begin({
    required ReadingLog log,
    required ReadingLog pending,
    required KhatmPlan? khatm,
    required int goal,
    required DateTime today,
  }) {
    final days = <String, int>{};
    final start = dateOnly(today);
    for (final e in [...log.days.entries, ...pending.days.entries]) {
      final day = parseDayKey(e.key);
      if (day == null || e.value.isEmpty || !day.isBefore(start) || daysBetween(day, start) > keepDays) continue;
      days[e.key] = khatm != null && !day.isBefore(khatm.startedOn) ? khatm.targetOn(day) : goal;
    }
    return QuranTargets(days: days, before: goal);
  }

  /// This record with [target] for [day]; days older than [keepDays] before
  /// it dropped. Itself when nothing changes.
  QuranTargets keeping(DateTime day, int target) {
    final key = ReadingLog.dayKey(day);
    if (days[key] == target) return this;
    return QuranTargets(
      days: {
        for (final e in days.entries)
          if (e.key != key && _kept(e.key, day)) e.key: e.value,
        key: target,
      },
      before: before,
    );
  }

  static bool _kept(String key, DateTime today) {
    final day = parseDayKey(key);
    return day != null && daysBetween(day, dateOnly(today)) <= keepDays;
  }

  Map<String, Object> toJson() => {'v': 1, 'before': before, 'days': days};

  /// Null if [json] is not this record; [dropped] is called when some days
  /// could not be read (the store then keeps the original aside).
  static QuranTargets? fromJson(Object? json, {VoidCallback? dropped}) {
    if (json is! Map || json['v'] != 1) return null;
    final before = json['before'], raw = json['days'];
    if (before is! int || before < 1 || raw is! Map) return null;
    final days = <String, int>{};
    for (final e in raw.entries) {
      final key = e.key, target = e.value;
      if (key is String && parseDayKey(key) != null && target is int && target >= 0) {
        days[key] = target;
      } else {
        dropped?.call();
      }
    }
    return QuranTargets(days: days, before: before);
  }

  @override
  bool operator ==(Object other) => other is QuranTargets && other.before == before && mapEquals(other.days, days);

  @override
  int get hashCode => Object.hash(before, days.length);
}
