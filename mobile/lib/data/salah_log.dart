/// The prayers the user noted, day by day, and the days they were excused
/// (PLAN.md §46). The heart's light is computed from it; nothing here is a
/// judgement: a prayer not noted is only not noted.
///
/// A day is a prayer day ([prayerDayOf]): from Fajr to the next Fajr, keyed
/// by the date of the Fajr that starts it, so an Isha prayed after midnight
/// belongs to the evening before.
library;

import 'package:flutter/foundation.dart';

import '../core/prayer/prayer_times.dart';
import 'khatm.dart' show dateOnly, daysBetween, parseDayKey;
import 'reading_stats.dart' show previousDay;
import 'reading_store.dart' show ReadingLog;

/// Days the user is excused from prayer, [from] to [to] inclusive; [to] is
/// null while it lasts ("until I end it"). Only the dates are kept, never a
/// reason.
@immutable
class ExcusedSpan {
  const ExcusedSpan(this.from, [this.to]);

  final DateTime from;
  final DateTime? to;

  bool covers(DateTime day) {
    final d = dateOnly(day);
    return !d.isBefore(from) && (to == null || !d.isAfter(to!));
  }

  Map<String, Object> toJson() => {
        'from': ReadingLog.dayKey(from),
        if (to != null) 'to': ReadingLog.dayKey(to!),
      };

  static ExcusedSpan? fromJson(Object? json) {
    if (json is! Map) return null;
    final from = parseDayKey(json['from']);
    final to = json['to'] == null ? null : parseDayKey(json['to']);
    if (from == null || (json['to'] != null && to == null) || (to != null && to.isBefore(from))) return null;
    return ExcusedSpan(from, to);
  }

  @override
  bool operator ==(Object other) => other is ExcusedSpan && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(from, to);
}

/// Prayers noted by prayer day, and the excused spans. Immutable.
@immutable
class SalahLog {
  const SalahLog({this.days = const {}, this.excused = const []});

  static const empty = SalahLog();

  /// Days older than this are dropped when a day is noted: as the reading log.
  static const keepDays = 400;

  final Map<String, Set<Prayer>> days;
  final List<ExcusedSpan> excused;

  Set<Prayer> on(DateTime day) => days[ReadingLog.dayKey(day)] ?? const {};

  /// The first day a prayer was noted: the salah counts in the light from
  /// then on (not noting is never read as not praying). Null before.
  DateTime? get firstNoted {
    DateTime? first;
    for (final e in days.entries) {
      if (e.value.isEmpty) continue;
      final day = parseDayKey(e.key);
      if (day != null && (first == null || day.isBefore(first))) first = day;
    }
    return first;
  }

  /// The excused span covering [day], if any.
  ExcusedSpan? excusedSpanOn(DateTime day) {
    for (final s in excused) {
      if (s.covers(day)) return s;
    }
    return null;
  }

  bool excusedOn(DateTime day) => excusedSpanOn(day) != null;

  /// [prayer] noted (or not) on [day]; days older than [keepDays] before
  /// [today] dropped.
  SalahLog noting(DateTime day, Prayer prayer, bool noted, {required DateTime today}) {
    assert(prayer.isCalled);
    final key = ReadingLog.dayKey(day);
    final now = {...on(day)};
    noted ? now.add(prayer) : now.remove(prayer);
    return SalahLog(
      days: {
        for (final e in days.entries)
          if (e.key != key && e.value.isNotEmpty && _kept(e.key, today)) e.key: e.value,
        if (now.isNotEmpty) key: Set.unmodifiable(now),
      },
      excused: excused,
    );
  }

  /// Excused from [from] (a prayer day) through [until] inclusive, or until
  /// ended when null. A span already covering [from] is replaced.
  SalahLog excusing(DateTime from, {DateTime? until}) {
    final start = dateOnly(from);
    return SalahLog(
      days: days,
      excused: [
        for (final s in excused)
          if (!s.covers(start)) s,
        ExcusedSpan(start, until == null ? null : dateOnly(until)),
      ],
    );
  }

  /// Prayers resumed on [today] (a prayer day): the span covering it ends
  /// the day before, or goes if it began today.
  SalahLog resuming(DateTime today) {
    final day = dateOnly(today);
    return SalahLog(
      days: days,
      excused: [
        for (final s in excused)
          if (!s.covers(day)) s else if (s.from.isBefore(day)) ExcusedSpan(s.from, previousDay(day)),
      ],
    );
  }

  static bool _kept(String key, DateTime today) {
    final day = parseDayKey(key);
    return day != null && daysBetween(day, dateOnly(today)) <= keepDays;
  }

  Map<String, Object> toJson() => {
        'v': 1,
        'days': {
          for (final e in days.entries)
            e.key: [
              for (final p in Prayer.called)
                if (e.value.contains(p)) p.name
            ],
        },
        'excused': [for (final s in excused) s.toJson()],
      };

  /// Null if [json] is not a salah log; [dropped] is called when some
  /// entries could not be read (the store then keeps the original aside).
  static SalahLog? fromJson(Object? json, {VoidCallback? dropped}) {
    if (json is! Map || json['v'] != 1 || json['days'] is! Map) return null;
    final days = <String, Set<Prayer>>{};
    for (final e in (json['days'] as Map).entries) {
      final list = e.value;
      if (e.key is! String || parseDayKey(e.key) == null || list is! List) {
        dropped?.call();
        continue;
      }
      final set = <Prayer>{};
      for (final name in list) {
        final p = Prayer.values.asNameMap()[name];
        if (p == null || !p.isCalled) {
          dropped?.call();
        } else {
          set.add(p);
        }
      }
      if (set.isNotEmpty) days[e.key as String] = Set.unmodifiable(set);
    }
    final excused = <ExcusedSpan>[];
    final raw = json['excused'];
    if (raw is List) {
      for (final item in raw) {
        final s = ExcusedSpan.fromJson(item);
        s == null ? dropped?.call() : excused.add(s);
      }
    } else if (raw != null) {
      dropped?.call();
    }
    return SalahLog(days: Map.unmodifiable(days), excused: List.unmodifiable(excused));
  }

  @override
  bool operator ==(Object other) =>
      other is SalahLog &&
      mapEquals(days.map((k, v) => MapEntry(k, v.length)), other.days.map((k, v) => MapEntry(k, v.length))) &&
      days.entries.every((e) => setEquals(e.value, other.days[e.key])) &&
      listEquals(excused, other.excused);

  @override
  int get hashCode => Object.hash(days.length, excused.length);
}

/// The prayer day [now] is in: before today's Fajr it is still yesterday's.
/// [fajr] is today's Fajr on the phone's clock, or null without a place
/// (then the calendar day).
DateTime prayerDayOf(DateTime now, DateTime? fajr) =>
    fajr != null && now.isBefore(fajr) ? previousDay(dateOnly(now)) : dateOnly(now);
