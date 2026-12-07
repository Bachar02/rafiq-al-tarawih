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
  const SalahLog({this.days = const {}, this.excused = const [], this.since});

  static const empty = SalahLog();

  /// Days older than this are dropped when a day is noted: as the reading log.
  static const keepDays = 400;

  final Map<String, Set<Prayer>> days;
  final List<ExcusedSpan> excused;

  /// The day the user first noted a prayer (PLAN.md §47.1): the salah
  /// counts in the light after it. Set once, by that first note, and never
  /// cleared by unchecking, so taking a note back cannot leave the light
  /// brighter than before. Null until then.
  final DateTime? since;

  Set<Prayer> on(DateTime day) => days[ReadingLog.dayKey(day)] ?? const {};

  /// The earliest day with a prayer noted now; [since] for a record saved
  /// before it was stored.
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
  /// [today] dropped. The first note ever sets [since] to [today]'s date, the
  /// day it was made, whichever day it is for.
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
      since: since ?? (noted ? dateOnly(today) : null),
    );
  }

  /// Excused from [from] (a prayer day) through [until] inclusive, or until
  /// ended when null. A span already covering [from] ends the day before (its
  /// earlier days stay excused), or goes if it began that day.
  SalahLog excusing(DateTime from, {DateTime? until}) {
    final start = dateOnly(from);
    return SalahLog(
      days: days,
      excused: [
        for (final s in excused)
          if (!s.covers(start)) s else if (s.from.isBefore(start)) ExcusedSpan(s.from, previousDay(start)),
        ExcusedSpan(start, until == null ? null : dateOnly(until)),
      ],
      since: since,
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
      since: since,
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
        if (since != null) 'since': ReadingLog.dayKey(since!),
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
    final rawSince = json['since'];
    final since = rawSince == null ? null : parseDayKey(rawSince);
    if (rawSince != null && since == null) dropped?.call();
    final log = SalahLog(days: Map.unmodifiable(days), excused: List.unmodifiable(excused));
    // A record from before [since] was stored: its first note stands for it.
    return SalahLog(days: log.days, excused: log.excused, since: since ?? log.firstNoted);
  }

  @override
  bool operator ==(Object other) =>
      other is SalahLog &&
      mapEquals(days.map((k, v) => MapEntry(k, v.length)), other.days.map((k, v) => MapEntry(k, v.length))) &&
      days.entries.every((e) => setEquals(e.value, other.days[e.key])) &&
      listEquals(excused, other.excused) &&
      other.since == since;

  @override
  int get hashCode => Object.hash(days.length, excused.length, since);
}

/// The prayer day [now] is in: before today's Fajr it is still yesterday's.
/// [fajr] is today's Fajr on the phone's clock, or null without a place
/// (then the calendar day).
DateTime prayerDayOf(DateTime now, DateTime? fajr) =>
    fajr != null && now.isBefore(fajr) ? previousDay(dateOnly(now)) : dateOnly(now);
